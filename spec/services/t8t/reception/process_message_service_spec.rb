require 'rails_helper'

RSpec.describe T8t::Reception::ProcessMessageService do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account, custom_attributes: {}) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, status: 'pending') }
  let(:seller) { create(:user, account: account, role: :agent, name: 'Julieta') }
  let(:second_seller) { create(:user, account: account, role: :agent, name: 'Marcos') }
  let(:monday_morning) { ActiveSupport::TimeZone['America/Argentina/Buenos_Aires'].parse('2026-12-14 10:00') }
  let(:config) do
    T8t::AccountConfig.for(account).tap do |record|
      record.update_module(:reception_bot, enabled: true, sellers: [
                             { 'id' => seller.id, 'presentation' => 'Hola, soy Julieta.' },
                             { 'id' => second_seller.id, 'presentation' => 'Hola, soy Marcos.' }
                           ], rubros: [
                             { 'label' => 'bici', 'keywords' => %w[bicicleta bici] },
                             { 'label' => 'aparatosgim', 'keywords' => ['spinning', 'bicicleta fija'] }
                           ])
      record.save!
    end
  end

  before { config }

  def incoming(content)
    create(:message, account: account, inbox: inbox, conversation: conversation, message_type: 'incoming', sender: contact,
                     content: content)
  end

  def run(content, now: monday_morning)
    message = incoming(content)
    described_class.new(conversation: conversation, message: message, now: now).perform
  end

  def outgoing_messages
    conversation.messages.where(message_type: :outgoing, private: false).order(:id).pluck(:content)
  end

  it 'greets and asks for the locality when the contact has none' do
    run('Hola')

    expect(outgoing_messages).to eq(['¡Hola! Gracias por escribirnos.', '¿De qué localidad nos escribís?'])
    expect(conversation.reload).to be_pending
    expect(T8t::Reception::LocalityService.new(conversation: conversation)).to be_pending
  end

  it 'saves the locality answer and derives to a seller' do
    run('Hola')
    run('Río Cuarto')

    expect(contact.reload.custom_attributes['localidad']).to eq('Río Cuarto')
    expect(conversation.reload).to be_open
    expect(conversation.assignee).to eq(seller)
    expect(outgoing_messages.last).to eq('Hola, soy Julieta.')
    expect(T8t::Reception::LocalityService.new(conversation: conversation)).not_to be_pending
  end

  it 'greets and derives directly when the contact already has a locality' do
    contact.update!(custom_attributes: { 'Localidad' => 'Córdoba' })

    run('Hola')

    expect(conversation.reload).to be_open
    expect(conversation.assignee).to eq(seller)
    expect(outgoing_messages).to eq(['¡Hola! Gracias por escribirnos.', 'Hola, soy Julieta.'])
  end

  it 'derives even when the locality answer does not look valid' do
    run('Hola')
    run('¿Cuánto sale?')

    expect(contact.reload.custom_attributes).not_to have_key('localidad')
    expect(conversation.reload).to be_open
  end

  it 'derives outside business hours with the configured messages' do
    afternoon = ActiveSupport::TimeZone['America/Argentina/Buenos_Aires'].parse('2026-12-14 14:00')
    contact.update!(custom_attributes: { 'localidad' => 'Córdoba' })

    run('Hola', now: afternoon)

    expect(outgoing_messages).to include('Te derivamos al sector especializado.',
                                         'Un asesor va a retomar tu consulta cuando esté en el local.')
    expect(outgoing_messages).not_to include('Hola, soy Julieta.')
    expect(conversation.reload).to be_open
  end

  it 'assigns sellers in round-robin order' do
    contact.update!(custom_attributes: { 'localidad' => 'Córdoba' })
    other_conversation = create(:conversation, account: account, inbox: inbox, contact: contact, status: 'pending')

    run('Hola')
    other_message = create(:message, account: account, inbox: inbox, conversation: other_conversation, message_type: 'incoming',
                                     sender: contact, content: 'Hola')
    described_class.new(conversation: other_conversation, message: other_message, now: monday_morning).perform

    expect(conversation.reload.assignee).to eq(seller)
    expect(other_conversation.reload.assignee).to eq(second_seller)
  end

  it 'labels the rubro and preserves the other labels' do
    conversation.update_labels(['cotizado'])

    run('Quiero una bicicleta fija')

    expect(conversation.reload.label_list).to include('cotizado', 'aparatosgim')
    expect(conversation.label_list).not_to include('bici')
  end

  it 'does not label ambiguous rubro text' do
    run('Busco bici y spinning')

    expect(conversation.reload.label_list).not_to include('bici', 'aparatosgim')
  end

  it 'sends the promotion reply when the customer asks for promotions' do
    config.update_module(:reception_bot, promotions: { enabled: true })
    config.save!
    allow(T8t::Reception::PromotionService).to receive(:new)
      .and_return(instance_double(T8t::Reception::PromotionService, reply: 'Promos: https://disden.com.ar/promociones/x/'))

    run('¿Tenés promociones?')

    expect(outgoing_messages).to eq(['¡Hola! Gracias por escribirnos.', 'Promos: https://disden.com.ar/promociones/x/',
                                     '¿De qué localidad nos escribís?'])
    expect(conversation.reload).to be_pending
  end

  it 'does not save a promotion request as the locality' do
    config.update_module(:reception_bot, promotions: { enabled: true })
    config.save!
    allow(T8t::Reception::PromotionService).to receive(:new)
      .and_return(instance_double(T8t::Reception::PromotionService, reply: 'Promos: https://disden.com.ar/promociones/x/'))

    run('Hola')
    run('Quiero promociones')

    expect(contact.reload.custom_attributes).not_to have_key('localidad')
  end

  it 'does nothing when the module is disabled' do
    config.update_module(:reception_bot, enabled: false)
    config.save!

    run('Hola')

    expect(conversation.reload).to be_pending
    expect(outgoing_messages).to be_empty
  end

  it 'does not derive twice for the same conversation' do
    contact.update!(custom_attributes: { 'localidad' => 'Córdoba' })

    run('Hola')
    messages_count = conversation.messages.count
    T8t::Reception::DerivationService.new(conversation: conversation, now: monday_morning).perform

    expect(conversation.messages.count).to eq(messages_count)
  end
end
