class T8t::ContactMessages::SendService
  def initialize(account:, conversation:, contact:, user:)
    @account = account
    @conversation = conversation
    @contact = contact
    @user = user
  end

  def perform
    validate!
    message = build_message
    message.save!
    message
  end

  private

  def validate!
    raise T8t::ContactMessages::Error, 'not_whatsapp' unless @conversation.inbox.channel.is_a?(Channel::Whatsapp)
    raise T8t::ContactMessages::Error, 'window_closed' unless @conversation.can_reply?
    raise T8t::ContactMessages::Error, 'no_phone' if phone_number.blank?
    raise T8t::ContactMessages::Error, 'invalid_contact' unless @contact.account_id == @account.id
  end

  def build_message
    message = @conversation.messages.build(
      account_id: @account.id,
      inbox_id: @conversation.inbox_id,
      message_type: :outgoing,
      private: false,
      sender: @user,
      content: contact_name,
      content_type: :text
    )
    message.attachments.build(
      account_id: @account.id,
      file_type: :contact,
      fallback_title: phone_number,
      meta: { 'firstName' => contact_name }
    )
    message
  end

  def contact_name
    @contact.name.presence || phone_number
  end

  def phone_number
    @contact.phone_number.to_s.strip
  end
end
