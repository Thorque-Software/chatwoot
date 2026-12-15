class T8t::Reception::MessageListener < BaseListener
  FRESH_MESSAGE_SECONDS = 30

  def message_created(event)
    message = event.data[:message]
    return unless processable_message?(message)

    conversation = message.conversation
    return unless conversation.pending?

    config = T8t::Reception::Config.new(conversation)
    return unless config.enabled?

    T8t::Reception::Scheduler.new(conversation: conversation, message: message).perform
  end

  private

  def processable_message?(message)
    return false unless incoming_chat_message?(message)
    return false if message.created_at < FRESH_MESSAGE_SECONDS.seconds.ago

    message.content.present? || message.attachments.any?
  end

  def incoming_chat_message?(message)
    message.present? && message.incoming? && !message.private? && !message.activity?
  end
end
