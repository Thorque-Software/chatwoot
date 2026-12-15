class T8t::PostSaleDeliveryListener < BaseListener
  def message_updated(event)
    message = event.data[:message]
    kind = message.content_attributes['t8t_kind'] || message.content_attributes['arroyo_kind']
    return unless kind == 'post_sale'

    follow_up = T8t::FollowUp.find_by(message_id: message.id, account_id: message.account_id)
    T8t::PostSale::DeliveryService.new(follow_up: follow_up).perform if follow_up
  end
end
