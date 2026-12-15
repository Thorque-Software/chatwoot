class T8t::Reception::ProcessMessageJob < ApplicationJob
  queue_as :default

  def perform(message_id)
    message = Message.find_by(id: message_id)
    return unless message

    conversation = message.conversation
    return unless latest_message?(conversation, message)

    T8t::Reception::ProcessMessageService.new(conversation: conversation, message: message).perform
  end

  private

  def latest_message?(conversation, message)
    latest = Redis::Alfred.get(T8t::Reception::Keys.latest_message(conversation))
    latest.blank? || latest.to_s == message.id.to_s
  rescue StandardError => e
    Rails.logger.warn "T8t reception debounce check: #{e.class} #{e.message}"
    true
  end
end
