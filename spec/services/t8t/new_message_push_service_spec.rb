require 'rails_helper'

RSpec.describe T8t::NewMessagePushService do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account, name: 'Ana', phone_number: '+5491100000000') }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, status: 'open') }
  let(:agent) { create(:user, account: account) }
  let!(:subscription) { create(:notification_subscription, :browser_push, user: agent) }
  let(:message) do
    create(:message, account: account, inbox: inbox, conversation: conversation, sender: contact,
                     message_type: 'incoming', private: false, content: 'Hola, quería consultar')
  end

  before do
    create(:inbox_member, inbox: inbox, user: agent)
    T8t::AccountConfig.for(account).tap do |config|
      config.update_module(:new_message_notifications, enabled: true)
      config.save!
    end
    allow(VapidService).to receive(:public_key).and_return('public_key')
    allow(VapidService).to receive(:private_key).and_return('private_key')
    allow(WebPush).to receive(:payload_send)
  end

  it 'sends a web push to browser subscriptions of inbox members' do
    described_class.new(message: message).perform

    expect(WebPush).to have_received(:payload_send) do |payload|
      data = JSON.parse(payload[:message])
      expect(data['title']).to eq('Mensaje nuevo de Ana')
      expect(data['body']).to eq('Hola, quería consultar')
      expect(data['tag']).to eq("t8t-message-#{account.id}-#{conversation.display_id}")
      expect(data['url']).to include("/app/accounts/#{account.id}/conversations/#{conversation.display_id}")
    end
  end

  it 'hides the message preview when show_preview is false' do
    T8t::AccountConfig.for(account).update_module(:new_message_notifications, show_preview: false).save!

    described_class.new(message: message).perform

    expect(WebPush).to have_received(:payload_send) do |payload|
      expect(JSON.parse(payload[:message])['body']).to eq('Tenés un mensaje nuevo.')
    end
  end

  it 'filters by configured inboxes' do
    T8t::AccountConfig.for(account).update_module(:new_message_notifications, inbox_ids: [inbox.id + 1]).save!

    described_class.new(message: message).perform

    expect(WebPush).not_to have_received(:payload_send)
  end

  it 'ignores conversations in pending status' do
    conversation.update!(status: 'pending')

    described_class.new(message: message).perform

    expect(WebPush).not_to have_received(:payload_send)
  end

  it 'ignores outgoing, private and non-contact messages' do
    outgoing = create(:message, account: account, inbox: inbox, conversation: conversation, sender: agent,
                                message_type: 'outgoing', content: 'Respuesta')
    described_class.new(message: outgoing).perform
    expect(WebPush).not_to have_received(:payload_send)

    private_note = create(:message, account: account, inbox: inbox, conversation: conversation, sender: contact,
                                    message_type: 'outgoing', private: true, content: 'Nota')
    described_class.new(message: private_note).perform
    expect(WebPush).not_to have_received(:payload_send)
  end

  it 'does nothing when the module is disabled' do
    T8t::AccountConfig.for(account).update_module(:new_message_notifications, enabled: false).save!

    described_class.new(message: message).perform

    expect(WebPush).not_to have_received(:payload_send)
  end

  it 'removes expired subscriptions' do
    response = instance_double(Net::HTTPResponse, body: 'Subscription is invalid')
    allow(WebPush).to receive(:payload_send).and_raise(WebPush::InvalidSubscription.new(response, 'fcm.googleapis.com'))
    allow(Rails.logger).to receive(:info)

    described_class.new(message: message).perform

    expect(NotificationSubscription.exists?(subscription.id)).to be(false)
  end

  it 'is registered in the async dispatcher' do
    expect(AsyncDispatcher.new.listeners.map { |item| item.class.name }).to include(T8t::NewMessageNotificationListener.name)
  end
end
