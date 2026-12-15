require 'rails_helper'

RSpec.describe T8t::Reception::LocalityTimeoutJob do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account, custom_attributes: {}) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, status: 'pending') }
  let(:seller) { create(:user, account: account, role: :agent, name: 'Julieta') }
  let(:config) do
    T8t::AccountConfig.for(account).tap do |record|
      record.update_module(:reception_bot, enabled: true, sellers: [{ 'id' => seller.id, 'presentation' => 'Hola, soy Julieta.' }])
      record.save!
    end
  end

  before { config }

  it 'derives when the locality question is still pending and the conversation is pending' do
    T8t::Reception::LocalityService.new(conversation: conversation).mark_pending!

    described_class.perform_now(conversation.id)

    expect(conversation.reload).to be_open
    expect(conversation.assignee).to eq(seller)
  end

  it 'does nothing when the client already answered' do
    described_class.perform_now(conversation.id)

    expect(conversation.reload).to be_pending
    expect(conversation.messages.where(private: false).count).to eq(0)
  end

  it 'does nothing when the module is disabled' do
    T8t::Reception::LocalityService.new(conversation: conversation).mark_pending!
    config.update_module(:reception_bot, enabled: false)
    config.save!

    described_class.perform_now(conversation.id)

    expect(conversation.reload).to be_pending
  end
end
