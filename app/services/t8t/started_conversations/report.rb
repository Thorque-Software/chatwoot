class T8t::StartedConversations::Report
  EMPTY_MESSAGES = {
    marketing: 0, utility: 0, authentication: 0, service_total: 0, service_free: 0, service_billable: 0
  }.freeze

  attr_reader :filters

  def initialize(filters:)
    @filters = filters
    @account = filters.account
    @pricing = T8t::StartedConversations::Pricing.new(filters.setting.module_config(:started_conversations))
  end

  def build
    inboxes = selected_inboxes
    inbox_ids = inboxes.map(&:id)
    started = conversation_stats(inboxes)
    usage = T8t::StartedConversations::MessageUsage.new(account: @account, filters: filters, pricing: @pricing)
                                                   .counts_by_inbox(inbox_ids)
    rows = inboxes.map { |inbox| inbox_row(inbox, started, usage) }
    {
      timezone: filters.timezone.tzinfo.name,
      since: filters.since_date.iso8601,
      until: filters.until_date.iso8601,
      currency: @pricing.currency,
      pricing: @pricing.as_json,
      totals: totals_for(rows),
      by_inbox: rows
    }
  end

  private

  def selected_inboxes
    @account.inboxes.where(id: filters.inbox_ids).includes(:channel).order(:name)
  end

  def conversation_stats(inboxes)
    result = inboxes.to_h do |inbox|
      [inbox.id, { all_conversations: 0, client_initiated: 0, marketing_started: 0 }]
    end
    scope = Conversation.where(account_id: @account.id, inbox_id: inboxes.map(&:id), created_at: filters.time_range)
    scope.group(:inbox_id).count.each do |inbox_id, count|
      result[inbox_id][:all_conversations] = count if result.key?(inbox_id)
    end
    first_message_rows(scope).each do |_, inbox_id, message_type, attributes|
      apply_first_message(result[inbox_id], message_type, attributes)
    end
    result.each_value { |row| row[:conversations] = row[:client_initiated] + row[:marketing_started] }
    result
  end

  def apply_first_message(row, message_type, attributes)
    return unless row

    if incoming_type?(message_type)
      row[:client_initiated] += 1
    elsif template_category(attributes) == 'MARKETING'
      row[:marketing_started] += 1
    end
  end

  def first_message_rows(scope)
    Message.unscoped
           .where(conversation_id: scope.select(:id), private: false, message_type: %i[incoming outgoing])
           .order(Arel.sql('messages.conversation_id ASC, messages.created_at ASC, messages.id ASC'))
           .pluck(Arel.sql('DISTINCT ON (messages.conversation_id) messages.conversation_id'),
                  :inbox_id, :message_type, :additional_attributes)
  end

  def incoming_type?(message_type)
    return true if message_type.to_s == 'incoming'
    return false unless message_type.to_s.match?(/\A\d+\z/)

    message_type.to_i == Message.message_types[:incoming]
  end

  def template_category(attributes)
    template_params = attributes.is_a?(Hash) ? attributes['template_params'] : nil
    return unless template_params.is_a?(Hash)

    category = template_params['category'].to_s.upcase
    %w[MARKETING UTILITY AUTHENTICATION].include?(category) ? category : 'MARKETING'
  end

  def inbox_row(inbox, started, usage)
    stats = started.fetch(inbox.id, { all_conversations: 0, conversations: 0, client_initiated: 0, marketing_started: 0 })
    messages = usage.fetch(inbox.id, EMPTY_MESSAGES)
    {
      id: inbox.id,
      name: inbox.name,
      phone_number: inbox.channel.try(:phone_number),
      conversations: stats[:conversations],
      client_initiated: stats[:client_initiated],
      business_initiated: stats[:all_conversations] - stats[:client_initiated],
      marketing_started: stats[:marketing_started],
      messages: messages,
      billable_messages: billable_messages(messages),
      cost: @pricing.costs_for(messages)
    }
  end

  def billable_messages(messages)
    messages[:marketing] + messages[:utility] + messages[:authentication] + messages[:service_billable]
  end

  def totals_for(rows)
    conversations = rows.sum { |row| row[:conversations] }
    client_initiated = rows.sum { |row| row[:client_initiated] }
    messages = EMPTY_MESSAGES.keys.index_with { |key| rows.sum { |row| row[:messages][key] } }
    costs = @pricing.costs_for(messages)
    {
      conversations: conversations,
      client_initiated: client_initiated,
      business_initiated: rows.sum { |row| row[:business_initiated] },
      marketing_started: rows.sum { |row| row[:marketing_started] },
      messages: messages,
      billable_messages: billable_messages(messages),
      cost: costs,
      average_cost_per_conversation: conversations.positive? ? (costs[:total] / conversations).round(4) : 0
    }
  end
end
