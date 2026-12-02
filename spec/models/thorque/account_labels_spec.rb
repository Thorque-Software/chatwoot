require 'rails_helper'

RSpec.describe Thorque::AccountLabels do
  let(:account) { create(:account) }
  let(:config) { Thorque::AccountConfig.for(account) }

  it 'uses the configured labels for the send exclusions' do
    config.merge_raw_config(
      'labels' => {
        'do_not_contact' => 'bloquear',
        'cancelled' => 'cancelado',
        'lost_legacy' => ['perdida-vieja']
      }
    )

    expect(config.send_exclusion_labels).to eq(%w[bloquear cancelado perdida-vieja])
    expect(config.post_sale_exclusion_labels).to eq(%w[bloquear cancelado])
  end

  it 'returns the configured rubro' do
    config.update_module(
      :post_sale,
      'rubros' => [
        { 'label' => 'bici', 'key' => 'bike', 'product' => 'una bici', 'post_sale_product' => 'tu bici' }
      ]
    )

    expect(config.rubro_for(['bici'])).to include('key' => 'bike', 'product' => 'una bici', 'post_sale_product' => 'tu bici')
  end

  it 'falls back to the generic rubro' do
    expect(config.rubro_for(['sin-rubro'])).to include(
      'key' => 'generic',
      'product' => 'lo que estabas viendo',
      'post_sale_product' => 'tu producto'
    )
  end
end
