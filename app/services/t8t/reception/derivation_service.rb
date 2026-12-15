# Abre la conversación pendiente, la asigna por turno a un asesor configurado y
# envía la presentación. Fuera de horario avisa que deriva y que el asesor
# retomará la consulta cuando esté en el local.
class T8t::Reception::DerivationService
  def initialize(conversation:, now: Time.current)
    @conversation = conversation
    @now = now
    @config = T8t::Reception::Config.new(conversation)
  end

  def perform
    return unless @config.enabled?
    return unless lock_acquired?

    @conversation.reload
    return unless @conversation.pending?

    derive
  rescue StandardError => e
    notify_error(e)
    nil
  end

  private

  def lock_acquired?
    count = Redis::Alfred.incr(T8t::Reception::Keys.derivation_lock(@conversation))
    Redis::Alfred.expire(T8t::Reception::Keys.derivation_lock(@conversation), 120)
    count == 1
  rescue StandardError => e
    Rails.logger.warn "T8t reception derivation lock: #{e.class} #{e.message}"
    true
  end

  def derive
    seller = next_seller
    return notify_error(StandardError.new('sin asesores configurados')) if seller.nil?

    in_hours = T8t::Reception::BusinessHours.new(@config).open?(@now)
    @conversation.bot_handoff!
    Conversations::AssignmentService.new(conversation: @conversation, assignee_id: seller['id'].to_i).perform
    send_derivation_messages(seller, in_hours)
    @conversation
  end

  def next_seller
    sellers = @config.sellers.select { |item| @conversation.account.users.exists?(id: item['id']) }
    return if sellers.empty?

    index = (Redis::Alfred.incr(T8t::Reception::Keys.round_robin(@conversation.account)) - 1) % sellers.size
    sellers[index]
  rescue StandardError
    sellers.first
  end

  def send_derivation_messages(seller, in_hours)
    if in_hours
      presentation = seller['presentation'].to_s
      send_message(presentation) if presentation.present?
    else
      send_message(@config.message('outside_hours_handoff'))
      send_message(@config.message('outside_hours_wait'))
    end
  end

  def send_message(content)
    return if content.blank?

    Messages::MessageBuilder.new(nil, @conversation,
                                 content: content, message_type: 'outgoing', private: false,
                                 content_attributes: { t8t_kind: 'reception_bot', arroyo_kind: 'reception_bot' }).perform
  end

  def notify_error(error)
    return if @conversation.reload.open? && @conversation.assignee_id.present?

    Messages::MessageBuilder.new(nil, @conversation,
                                 content: "Error derivación: #{error.message}", message_type: 'outgoing', private: true,
                                 content_attributes: { t8t_kind: 'reception_bot_error', arroyo_kind: 'reception_bot_error' }).perform
  rescue StandardError => e
    Rails.logger.error "T8t reception derivation error: #{e.class} #{e.message}"
    nil
  end
end
