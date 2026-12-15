require 'rails_helper'

RSpec.describe T8t::AccountConfig do
  let(:account) { create(:account) }
  let(:config) { described_class.for(account) }

  describe '.for' do
    it 'builds a record with the defaults when the account has none' do
      expect(config).to be_new_record
      expect(config.config).to eq(described_class::DEFAULTS)
    end

    it 'returns the saved record of the account' do
      config.save!

      expect(described_class.for(account)).to eq(config)
    end
  end

  describe '#config' do
    it 'applies the defaults over the stored values' do
      config.update_module(:post_sale, enabled: true)

      expect(config.config['modules']['post_sale']).to include(
        'enabled' => true,
        'send_hour_local' => 10
      )
    end

    it 'does not mutate the defaults through the returned config' do
      config.config['modules']['sales_panel']['seller_ids'] << 99

      expect(described_class::DEFAULTS['modules']['sales_panel']['seller_ids']).to be_empty
    end
  end

  describe '#module_config' do
    it 'returns the defaults of the module' do
      expect(config.module_config(:sales_panel)).to include(
        'enabled' => false,
        'funnel_enabled' => false,
        'legacy_balanced_assignment' => false
      )
    end

    it 'returns the new message notifications defaults' do
      expect(config.module_config(:new_message_notifications)).to eq(
        'enabled' => false,
        'inbox_ids' => [],
        'show_preview' => true
      )
    end

    it 'returns the reception bot defaults' do
      expect(config.module_config(:reception_bot)).to include(
        'enabled' => false,
        'inbox_ids' => [],
        'debounce_seconds' => 8,
        'locality_timeout_minutes' => 30,
        'locality_attribute' => 'localidad',
        'promotions' => include('enabled' => false, 'endpoint' => '', 'max_results' => 3),
        'rubros' => []
      )
    end

    it 'returns the marketing templates defaults' do
      expect(config.module_config(:marketing_templates)).to eq('enabled' => false)
    end

    it 'returns the started conversations defaults' do
      expect(config.module_config(:started_conversations)).to include(
        'enabled' => false,
        'inbox_ids' => [],
        'currency' => 'USD',
        'marketing_message_cost' => 0.0618,
        'service_message_cost' => 0.026,
        'free_service_messages_per_month' => 1000
      )
    end

    it 'returns an empty hash for an unknown module' do
      expect(config.module_config(:unknown)).to eq({})
    end
  end

  describe '#module_enabled?' do
    it 'is false by default' do
      expect(config.module_enabled?(:post_sale)).to be(false)
    end

    it 'follows the stored value' do
      config.update_module(:post_sale, enabled: true)

      expect(config.module_enabled?(:post_sale)).to be(true)
    end
  end

  describe '#update_module' do
    it 'deep merges the changes' do
      config.update_module(:post_sale, stages: { d7: { days: 8 } })

      expect(config.module_config(:post_sale)['stages']['d7']).to include('days' => 8, 'template' => nil)
      expect(config.module_config(:post_sale)['stages']['d1']).to include('days' => 1)
    end

    it 'rejects unknown modules' do
      expect { config.update_module(:unknown, enabled: true) }.to raise_error(KeyError)
    end
  end

  describe 'native account feature form sync' do
    it 'updates the T8t modules from the account feature flags submitted in Super Admin' do
      account.update!(t8t_module_flags: { '_present' => '1', 'post_sale' => '1', 'marketing_templates' => '1' })

      config = described_class.for(account)
      expect(config.module_enabled?(:post_sale)).to be(true)
      expect(config.module_enabled?(:marketing_templates)).to be(true)
      expect(config.module_enabled?(:started_conversations)).to be(false)

      account.update!(t8t_module_flags: { '_present' => '1', 'marketing_templates' => '1' })
      updated = described_class.for(account).reload
      expect(updated.module_enabled?(:post_sale)).to be(false)
      expect(updated.module_enabled?(:marketing_templates)).to be(true)
    end
  end

  describe '#labels' do
    it 'exposes the default label roles' do
      expect(config.labels).to include(
        'won' => 'vendido',
        'lost' => 'no-interesado',
        'follow_up' => 'seguimiento',
        'do_not_contact' => 'no-contactar'
      )
    end
  end
end
