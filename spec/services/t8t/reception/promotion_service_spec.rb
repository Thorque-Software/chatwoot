require 'rails_helper'

RSpec.describe T8t::Reception::PromotionService do
  subject(:service) do
    described_class.new(conversation: conversation, message: message, config: config, ai_service: ai, catalog: catalog)
  end

  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact) }
  let(:message) { build_stubbed(:message, content: '¿Tenés promos de composite?') }
  let(:ai) { instance_double(T8t::Reception::PromotionAiService) }
  let(:catalog) { instance_double(T8t::Reception::PromotionCatalog) }
  let(:config) do
    record = T8t::AccountConfig.for(account)
    record.update_module(:reception_bot, promotions: {
                           enabled: true,
                           endpoint: 'https://disden.example/wp-json/wp/v2/promociones',
                           general_url: 'https://disden.example/promociones-disden',
                           max_results: 3
                         })
    record.save!
    T8t::Reception::Config.new(conversation)
  end
  let(:promotions) do
    [
      { title: 'Composite Forma', link: 'https://disden.example/promociones/composite-forma/' },
      { title: 'Composite Universal', link: 'https://disden.example/promociones/composite-universal/' }
    ]
  end

  before do
    allow(ai).to receive(:detect_promotion_request).with(message.content).and_return(asks_promotions: true, query: 'composite')
    allow(catalog).to receive(:search).with('composite').and_return(promotions)
  end

  it 'does nothing when promotions are disabled' do
    record = T8t::AccountConfig.for(account)
    record.update_module(:reception_bot, promotions: { enabled: false })
    record.save!
    disabled_config = T8t::Reception::Config.new(conversation)

    service = described_class.new(
      conversation: conversation, message: message, config: disabled_config, ai_service: ai, catalog: catalog
    )

    expect(service.reply).to be_nil
    expect(ai).not_to have_received(:detect_promotion_request)
  end

  it 'ignores messages that are not asking for promotions' do
    allow(ai).to receive(:detect_promotion_request).and_return(asks_promotions: false, query: '')

    expect(service.reply).to be_nil
  end

  it 'returns the AI reply when it uses only allowed links' do
    reply = "Tenemos estas promos:\n- Composite Forma: https://disden.example/promociones/composite-forma/"
    allow(ai).to receive(:compose_reply).and_return(reply)

    expect(service.reply).to eq(reply)
  end

  it 'falls back to the template when the AI invents a link' do
    allow(ai).to receive(:compose_reply).and_return('Mirá https://inventado.example/promo/')

    expect(service.reply).to include('Composite Forma', 'https://disden.example/promociones/composite-forma/')
    expect(service.reply).not_to include('inventado.example')
  end

  it 'sends the general link when the customer asks for promotions without a query' do
    allow(ai).to receive(:detect_promotion_request).and_return(asks_promotions: true, query: '')

    expect(service.reply).to include('https://disden.example/promociones-disden')
    expect(catalog).not_to have_received(:search)
  end

  it 'sends the general link when no promotions match' do
    allow(catalog).to receive(:search).with('composite').and_return([])

    expect(service.reply).to include('https://disden.example/promociones-disden')
  end
end
