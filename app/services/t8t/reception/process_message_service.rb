# Flujo de entrada del bot nativo: en una conversación pendiente saluda, pide
# la localidad si el contacto no la tiene, guarda la respuesta y deriva. En
# paralelo clasifica el rubro de la conversación.
class T8t::Reception::ProcessMessageService
  def initialize(conversation:, message:, now: Time.current)
    @conversation = conversation
    @message = message
    @now = now
    @config = T8t::Reception::Config.new(conversation)
    @locality = T8t::Reception::LocalityService.new(conversation: @conversation, config: @config)
  end

  def perform
    return unless @config.enabled?

    @conversation.reload
    return unless @conversation.pending?

    classify_rubro
    @promotion_reply = build_promotion_reply
    handle_locality
  end

  private

  def classify_rubro
    return if @message.content.blank?

    T8t::Reception::LabelService.new(conversation: @conversation, text: @message.content, config: @config).perform
  rescue StandardError => e
    Rails.logger.warn "T8t reception rubro: #{e.class} #{e.message}"
  end

  def build_promotion_reply
    T8t::Reception::PromotionService.new(conversation: @conversation, message: @message, config: @config).reply
  rescue StandardError => e
    Rails.logger.warn "T8t reception promotions: #{e.class} #{e.message}"
    nil
  end

  def handle_locality
    if @locality.pending?
      clear_pending_and_save
      send_message(@promotion_reply)
      T8t::Reception::DerivationService.new(conversation: @conversation, now: @now).perform
    elsif @locality.stored?
      send_message(@config.message('greeting'))
      send_message(@promotion_reply)
      T8t::Reception::DerivationService.new(conversation: @conversation, now: @now).perform
    else
      ask_locality
    end
  end

  def clear_pending_and_save
    @locality.clear_pending!
    @locality.save_from_text(@message.content)
  rescue StandardError => e
    Rails.logger.warn "T8t reception locality save: #{e.class} #{e.message}"
  end

  def ask_locality
    send_message(@config.message('greeting'))
    send_message(@promotion_reply)
    send_message(@config.message('ask_locality'))
    @locality.mark_pending!
    T8t::Reception::LocalityTimeoutJob.set(wait: @config.locality_timeout).perform_later(@conversation.id)
  end

  def send_message(content)
    return if content.blank?

    Messages::MessageBuilder.new(nil, @conversation,
                                 content: content, message_type: 'outgoing', private: false,
                                 content_attributes: { t8t_kind: 'reception_bot', arroyo_kind: 'reception_bot' }).perform
  end
end
