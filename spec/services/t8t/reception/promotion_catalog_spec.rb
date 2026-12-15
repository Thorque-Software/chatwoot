require 'rails_helper'

RSpec.describe T8t::Reception::PromotionCatalog do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact) }
  let(:endpoint) { 'https://disden.example/wp-json/wp/v2/promociones' }
  let(:config) do
    record = T8t::AccountConfig.for(account)
    record.update_module(:reception_bot, promotions: {
                           enabled: true,
                           endpoint: endpoint,
                           general_url: 'https://disden.example/promociones-disden',
                           max_results: 3,
                           timeout_seconds: 2
                         })
    record.save!
    T8t::Reception::Config.new(conversation)
  end

  it 'queries published promotions only and filters drafts defensively' do
    stub_request(:get, endpoint)
      .with(query: hash_including('status' => 'publish', 'search' => 'composite', 'per_page' => '3'))
      .to_return(
        status: 200,
        body: [
          { id: 1, status: 'publish', title: { rendered: 'Composite &amp; Forma' }, link: 'https://disden.example/promociones/composite/' },
          { id: 2, status: 'draft', title: { rendered: 'Borrador' }, link: 'https://disden.example/promociones/borrador/' },
          { id: 3, status: 'publish', title: { rendered: 'Otro dominio' }, link: 'https://otro.example/promo/' }
        ].to_json,
        headers: { 'Content-Type' => 'application/json' }
      )

    result = described_class.new(config).search('composite')

    expect(result).to eq([{ title: 'Composite & Forma', link: 'https://disden.example/promociones/composite/' }])
  end

  it 'returns an empty list when WordPress fails' do
    stub_request(:get, endpoint).with(query: hash_including('search' => 'composite')).to_timeout

    expect(described_class.new(config).search('composite')).to be_empty
  end

  it 'returns an empty list when the endpoint is not configured' do
    allow(config).to receive(:promotion_endpoint).and_return('')

    expect(described_class.new(config).search('composite')).to be_empty
  end
end
