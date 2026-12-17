require 'rails_helper'

RSpec.describe 'Api::V1::Accounts::T8t::ContactMessagesController', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:channel) do
    create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false,
                              validate_provider_config: false)
  end
  let(:inbox) { channel.inbox }
  let(:customer) { create(:contact, account: account, name: 'Cliente', phone_number: '+5491100000099') }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: customer, status: 'open') }
  let(:shared_contact) { create(:contact, account: account, name: 'Ana Perez', phone_number: '+5491100000000') }
  let(:other_contact) { create(:contact, account: account, name: 'Bruno Diaz', phone_number: '+5491100000001') }
  let(:base) { "/api/v1/accounts/#{account.id}/t8t/contact_messages" }

  before do
    create(:inbox_member, inbox: inbox, user: agent)
    create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming,
                     sender: customer, content: 'Hola')
  end

  def enable_module!
    T8t::AccountConfig.for(account).update_module(:send_contacts, enabled: true).save!
  end

  describe 'GET /t8t/contact_messages/contacts' do
    before do
      shared_contact
      other_contact
      create(:contact, account: account, name: 'Sin telefono')
    end

    it 'requires the module to be enabled' do
      get "#{base}/contacts", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:forbidden)
    end

    it 'lists only contacts with a phone number and filters by name or phone' do
      enable_module!

      get "#{base}/contacts", headers: agent.create_new_auth_token
      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('name')).to contain_exactly('Ana Perez', 'Bruno Diaz', 'Cliente')

      get "#{base}/contacts", params: { q: 'ana' }, headers: agent.create_new_auth_token
      expect(response.parsed_body['payload'].sole).to include(
        'id' => shared_contact.id, 'name' => 'Ana Perez', 'phone_number' => '+5491100000000'
      )

      get "#{base}/contacts", params: { q: '00001' }, headers: agent.create_new_auth_token
      expect(response.parsed_body['payload'].sole['name']).to eq('Bruno Diaz')
    end
  end

  describe 'POST /t8t/contact_messages' do
    before { enable_module! }

    it 'creates an outgoing message with a contact attachment' do
      post base, params: { conversation_id: conversation.display_id, contact_id: shared_contact.id },
                 headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:created)
      message = conversation.messages.outgoing.order(:id).last
      expect(message).to have_attributes(content: 'Ana Perez', sender: agent, private: false)
      attachment = message.attachments.sole
      expect(attachment).to have_attributes(
        file_type: 'contact',
        fallback_title: '+5491100000000',
        meta: { 'firstName' => 'Ana Perez' }
      )
      expect(response.parsed_body.dig('message', 'attachments').sole).to include(
        'file_type' => 'contact', 'fallback_title' => '+5491100000000'
      )
    end

    it 'rejects non-WhatsApp conversations' do
      other_conversation = create(:conversation, account: account, contact: customer)
      create(:inbox_member, inbox: other_conversation.inbox, user: agent)

      post base, params: { conversation_id: other_conversation.display_id, contact_id: shared_contact.id },
                 headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['errors']).to include(I18n.t('t8t.contact_messages.errors.not_whatsapp'))
    end

    it 'rejects conversations with a closed 24-hour window' do
      closed_conversation = create(:conversation, account: account, inbox: inbox, contact: customer)

      post base, params: { conversation_id: closed_conversation.display_id, contact_id: shared_contact.id },
                 headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['errors']).to include(I18n.t('t8t.contact_messages.errors.window_closed'))
    end

    it 'rejects contacts without a phone number' do
      contact_without_phone = create(:contact, account: account, name: 'Sin telefono')

      post base, params: { conversation_id: conversation.display_id, contact_id: contact_without_phone.id },
                 headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['errors']).to include(I18n.t('t8t.contact_messages.errors.no_phone'))
    end

    it 'requires access to the conversation' do
      outsider = create(:user, account: account, role: :agent)

      post base, params: { conversation_id: conversation.display_id, contact_id: shared_contact.id },
                 headers: outsider.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
