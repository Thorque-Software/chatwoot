class Arroyo::Commercial::FollowUpList
  STATUSES = %w[scheduled awaiting_finish finished paused unenrolled].freeze
  DEFAULT_PER_PAGE = 25
  MAX_PER_PAGE = 100

  pattr_initialize [:account!, { page: 1, per_page: DEFAULT_PER_PAGE, status: nil }]

  def as_json
    summaries = all_summaries
    filtered = filtered_summaries(summaries)
    {
      follow_ups: detail_rows(paginated_summaries(filtered)),
      totals: totals(summaries),
      agenda: agenda(filtered),
      meta: meta(filtered.size)
    }
  end

  def row_for(conversation)
    opportunity = Arroyo::Opportunity.where(account: account, conversation: conversation).includes(events: :message).order(:id).last
    row(conversation, opportunity, schedule: build_schedule(conversation, opportunity, labels: false))
  end

  private

  def all_summaries
    @all_summaries ||= begin
      summaries = conversations.map do |conversation|
        opportunity = latest[conversation.id]
        schedule = build_schedule(conversation, opportunity)
        row_status = status(schedule)
        next_at = schedule.next_at if row_status == 'scheduled'

        {
          conversation: conversation,
          opportunity: opportunity,
          schedule: schedule,
          status: row_status,
          next_at: next_at&.iso8601
        }
      end
      summaries.sort_by { |item| [item[:next_at] || 'z', item[:conversation].display_id] }
    end
  end

  def filtered_summaries(summaries)
    return summaries if @status.blank?

    summaries.select { |item| item[:status] == @status }
  end

  def paginated_summaries(summaries)
    summaries.drop((page - 1) * per_page).first(per_page)
  end

  def detail_rows(summaries)
    summaries.map do |summary|
      row(
        summary[:conversation],
        summary[:opportunity],
        schedule: summary[:schedule],
        known_status: summary[:status]
      )
    end
  end

  def page
    [@page.to_i, 1].max
  end

  def per_page
    value = @per_page.to_i
    value = DEFAULT_PER_PAGE if value <= 0
    [value, MAX_PER_PAGE].min
  end

  def meta(total)
    total_pages = (total.to_f / per_page).ceil
    {
      page: page,
      per_page: per_page,
      total_count: total,
      total_pages: total_pages,
      next_page: page < total_pages ? page + 1 : nil,
      prev_page: page > 1 ? page - 1 : nil
    }
  end

  def ids
    @ids ||= begin
      enrolled = Arroyo::Opportunity.where(account: account).joins(:events).where(arroyo_opportunity_events: { kind: 'follow_up_enrolled' })
      account.conversations.tagged_with(setting.follow_up_label).pluck(:id) | enrolled.distinct.pluck(:conversation_id)
    end
  end

  def setting
    settings
  end

  def latest
    @latest ||= begin
      scope = Arroyo::Opportunity.where(account: account, conversation_id: ids)
      scope.where(id: scope.select('MAX(arroyo_opportunities.id)').group(:conversation_id))
           .includes(:account, :assignee, inbox: :channel, events: :message, conversation: :contact).index_by(&:conversation_id)
    end
  end

  def conversations
    @conversations ||= account.conversations.where(id: ids).includes(:contact, :assignee)
  end

  def contact_labels_by_id
    @contact_labels_by_id ||= begin
      contact_ids = conversations.map(&:contact_id).uniq
      taggings = ActsAsTaggableOn::Tagging.where(
        taggable_type: 'Contact',
        taggable_id: contact_ids,
        context: 'labels'
      ).includes(:tag)

      taggings.group_by(&:taggable_id).transform_values { |items| items.map { |item| item.tag.name } }
    end
  end

  def row(conversation, opportunity, schedule: nil, known_status: nil)
    schedule ||= build_schedule(conversation, opportunity)
    row_status = known_status || status(schedule)
    enrolled = row_status != 'unenrolled'
    { conversation_id: conversation.display_id, contact_name: conversation.contact.name, contact_phone: conversation.contact.phone_number,
      assignee: conversation.assignee && { id: conversation.assignee_id, name: conversation.assignee.available_name },
      advisor_alias: advisor_alias(conversation, opportunity), opportunity_reference: opportunity&.reference, status: row_status,
      sent_count: enrolled ? schedule.sent_count : legacy_count(conversation),
      steps: enrolled ? schedule.steps : legacy_steps(conversation) }.merge(schedule_fields(schedule, row_status))
  end

  def build_schedule(conversation, opportunity, labels: true)
    return unless opportunity

    attrs = { opportunity: opportunity, setting: settings }
    if labels
      attrs[:conversation_labels] = conversation.cached_label_list_array
      attrs[:contact_labels] = contact_labels_by_id.fetch(conversation.contact_id, [])
    end

    Arroyo::Commercial::FollowUpSchedule.new(**attrs)
  end

  def schedule_fields(schedule, status)
    next_at = schedule.next_at if status == 'scheduled'
    { next_at: next_at&.iso8601, next_step: next_step(schedule, next_at), due_today: next_at.present? && schedule.due?,
      enrolled_at: schedule&.enrolled_at&.iso8601, finished_at: finished_at(schedule, status),
      blocked_reason: blocked_reason(schedule, status), can_send_now: status == 'scheduled' && schedule.allowed?,
      can_reschedule: next_at.present?, can_enroll: status == 'unenrolled' }
  end

  def next_step(schedule, next_at)
    schedule.sent_count + 1 if next_at
  end

  def finished_at(schedule, status)
    schedule.finished_at&.iso8601 if status == 'finished'
  end

  def status(schedule)
    return 'unenrolled' unless schedule&.enrolled_at
    return schedule.sent_count >= 3 ? 'awaiting_finish' : 'scheduled' if schedule.active?

    schedule.sent_count >= 3 ? 'finished' : 'paused'
  end

  def blocked_reason(schedule, status)
    return 'not_enrolled' if status == 'unenrolled'

    schedule.blocked_reason if %w[scheduled awaiting_finish].include?(status)
  end

  # Antes de inscribirse, lo enviado por el flujo anterior solo está en los atributos de la conversación.
  def legacy_count(conversation)
    conversation.custom_attributes['seguimiento_envios'].to_i.clamp(0, 3)
  end

  def legacy_steps(conversation)
    date = conversation.custom_attributes['seguimiento_ultimo_envio'].to_s
    last = "#{date}T10:00:00-03:00" if date.match?(/\A\d{4}-\d{2}-\d{2}\z/)
    count = legacy_count(conversation)
    (1..3).map do |step|
      { step: step, status: step <= count ? 'sent' : 'pending', sent_at: (last if step == count), scheduled_for: nil }
    end
  end

  def advisor_alias(conversation, opportunity)
    name = (opportunity&.assignee || conversation.assignee)&.available_name
    name && settings.follow_up_signature(name)
  end

  def totals(rows)
    STATUSES.index_with { |status| rows.count { |item| item[:status] == status } }
  end

  def agenda(rows)
    zone = ActiveSupport::TimeZone[settings.config['timezone']]
    rows.filter_map { |item| Time.iso8601(item[:next_at]).in_time_zone(zone).to_date if item[:next_at] }
        .tally.sort.map { |date, count| { date: date.iso8601, count: count } }
  end

  def settings
    @settings ||= Arroyo::Setting.for(account)
  end
end
