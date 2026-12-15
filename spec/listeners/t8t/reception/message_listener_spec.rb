require 'rails_helper'

RSpec.describe T8t::Reception::MessageListener do
  let(:listener) { described_class.instance }
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, status: 'pending') }
  let(:message) do
    create(:message, account: account, inbox: inbox, conversation: conversation, message_type: 'incoming', sender: contact,
                     content: 'Hola')
  end

  before do
    T8t::AccountConfig.for(account).tap do |config|
      config.update_module(:reception_bot, enabled: true)
      config.save!
    end
  end

  def event_for(record)
    Events::Base.new('message.created', Time.zone.now, message: record)
  end

  it 'schedules the debounced processing for an incoming pending message' do
    expect { listener.message_created(event_for(message)) }
      .to have_enqueued_job(T8t::Reception::ProcessMessageJob)
    expect(Redis::Alfred.get(T8t::Reception::Keys.latest_message(conversation))).to eq(message.id.to_s)
  end

  it 'ignores outgoing messages' do
    outgoing = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: 'outgoing', sender: contact,
                                content: 'Hola', private: false)

    expect { listener.message_created(event_for(outgoing)) }.not_to have_enqueued_job(T8t::Reception::ProcessMessageJob)
  end

  it 'ignores private notes' do
    note = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: 'outgoing', sender: contact,
                            content: 'nota', private: true)

    expect { listener.message_created(event_for(note)) }.not_to have_enqueued_job(T8t::Reception::ProcessMessageJob)
  end

  it 'ignores conversations that are not pending' do
    conversation.update!(status: 'open')

    expect { listener.message_created(event_for(message)) }.not_to have_enqueued_job(T8t::Reception::ProcessMessageJob)
  end

  it 'ignores old messages' do
    old = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: 'incoming', sender: contact,
                           content: 'Hola', created_at: 1.minute.ago)

    expect { listener.message_created(event_for(old)) }.not_to have_enqueued_job(T8t::Reception::ProcessMessageJob)
  end

  it 'is registered in the async dispatcher' do
    expect(AsyncDispatcher.new.listeners.map { |item| item.class.name }).to include(described_class.name)
  end
end
