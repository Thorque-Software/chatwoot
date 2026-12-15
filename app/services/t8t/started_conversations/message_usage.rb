class T8t::StartedConversations::MessageUsage
  CATEGORIES = %w[MARKETING UTILITY AUTHENTICATION SERVICE].freeze

  def initialize(account:, filters:, pricing:)
    @account = account
    @filters = filters
    @pricing = pricing
  end

  def counts_by_inbox(inbox_ids)
    monthly = monthly_counts(inbox_ids)
    before = before_range_counts(inbox_ids)
    inbox_ids.index_with do |inbox_id|
      summarize(inbox_id, monthly[inbox_id] || {}, before)
    end
  end

  private

  def summarize(inbox_id, months, before)
    service_total = total_for(months, 'SERVICE')
    billable_service = billable_service_messages(inbox_id, months, before)
    {
      marketing: total_for(months, 'MARKETING'),
      utility: total_for(months, 'UTILITY'),
      authentication: total_for(months, 'AUTHENTICATION'),
      service_total: service_total,
      service_free: service_total - billable_service,
      service_billable: billable_service
    }
  end

  def total_for(months, category)
    months.values.sum { |counts| counts[category].to_i }
  end

  def billable_service_messages(inbox_id, months, before_range)
    free = @pricing.free_service_messages
    first_month = @filters.since_date.strftime('%Y-%m')
    months.sum do |month, values|
      before = month == first_month ? before_range.fetch(inbox_id, 0).to_i : 0
      total = before + values['SERVICE'].to_i
      [total - free, 0].max - [before - free, 0].max
    end
  end

  def monthly_counts(inbox_ids)
    rows = scoped_messages(inbox_ids, @filters.time_range)
           .group(Arel.sql('messages.inbox_id'), Arel.sql(month_sql), Arel.sql(category_sql))
           .pluck(Arel.sql('messages.inbox_id'), Arel.sql(month_sql), Arel.sql(category_sql), Arel.sql('COUNT(*)'))
    rows.each_with_object(empty_months_by_inbox) do |(inbox_id, month, category, count), result|
      result[inbox_id][month][category] = count.to_i
    end
  end

  def empty_months_by_inbox
    Hash.new do |by_inbox, inbox_id|
      by_inbox[inbox_id] = Hash.new { |by_month, month| by_month[month] = CATEGORIES.index_with(0) }
    end
  end

  def before_range_counts(inbox_ids)
    month_start = @filters.timezone.local(@filters.since_date.year, @filters.since_date.month, 1).beginning_of_day
    return {} unless @filters.time_range.begin > month_start

    scoped_messages(inbox_ids, month_start...@filters.time_range.begin)
      .where(Arel.sql("#{template_params_sql} IS NULL"))
      .group(:inbox_id)
      .count
  end

  def scoped_messages(inbox_ids, range)
    Message.unscoped
           .where(account_id: @account.id, inbox_id: inbox_ids, private: false,
                  message_type: %i[outgoing template], status: %i[delivered read], created_at: range)
           .where.not(content_type: :voice_call)
  end

  def month_sql
    tz = ActiveRecord::Base.connection.quote(@filters.timezone.tzinfo.name)
    "to_char((messages.created_at AT TIME ZONE 'UTC') AT TIME ZONE #{tz}, 'YYYY-MM')"
  end

  def template_params_sql
    "NULLIF(COALESCE(messages.additional_attributes, '{}'::jsonb) -> 'template_params', 'null'::jsonb)"
  end

  def category_sql
    category = "UPPER(COALESCE(messages.additional_attributes #>> '{template_params,category}', ''))"
    <<~SQL.squish
      CASE
        WHEN #{template_params_sql} IS NOT NULL THEN
          CASE WHEN #{category} IN ('UTILITY', 'AUTHENTICATION') THEN #{category} ELSE 'MARKETING' END
        ELSE 'SERVICE'
      END
    SQL
  end
end
