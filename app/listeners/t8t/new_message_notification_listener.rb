class T8t::NewMessageNotificationListener < BaseListener
  def message_created(event)
    T8t::NewMessagePushService.new(message: event.data[:message]).perform
  end
end
