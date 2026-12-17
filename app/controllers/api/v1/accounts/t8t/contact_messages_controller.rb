class Api::V1::Accounts::T8t::ContactMessagesController < Api::V1::Accounts::BaseController
  before_action :require_enabled
  rescue_from ::T8t::ContactMessages::Error, with: :render_error

  def contacts
    authorize Contact, :index?
    contacts = ::T8t::ContactMessages::ContactSearch.new(account: Current.account, query: params[:q]).perform
    render json: { payload: contacts.map { |contact| contact_payload(contact) } }
  end

  def create
    conversation = Current.account.conversations.find_by!(display_id: params.require(:conversation_id))
    authorize conversation, :show?
    contact = Current.account.contacts.find(params.require(:contact_id))
    message = ::T8t::ContactMessages::SendService.new(
      account: Current.account, conversation: conversation, contact: contact, user: Current.user
    ).perform
    render json: { message: message.push_event_data }, status: :created
  end

  private

  def require_enabled
    return if ::T8t::Setting.for(Current.account).feature_enabled?(:send_contacts)

    raise ::T8t::ContactMessages::Error, 'disabled'
  end

  def contact_payload(contact)
    {
      id: contact.id,
      name: contact.name,
      phone_number: contact.phone_number,
      thumbnail: contact.avatar_url
    }
  end

  def render_error(error)
    render json: { errors: [error.message] }, status: error.status
  end
end
