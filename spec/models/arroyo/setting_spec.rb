require 'rails_helper'

RSpec.describe Arroyo::Setting do
  let(:account) { create(:account) }
  let(:setting) { described_class.for(account) }

  it 'uses the new account config table' do
    expect(described_class.table_name).to eq('thorque_account_configs')
  end

  describe '.for' do
    it 'builds a record with the defaults when the account has none' do
      expect(setting).to be_new_record
      expect(setting.config).to eq(Thorque::AccountConfig::DEFAULTS)
    end

    it 'returns the saved record of the account' do
      setting.save!

      expect(described_class.for(account)).to eq(setting)
    end
  end

  describe '#legacy_config' do
    it 'maps the new modules to the old sections' do
      setting.update_module(:sales_panel, enabled: true, funnel_enabled: true, funnel_board_enabled: true)
      setting.update_module(:post_sale, enabled: true)

      expect(setting.section(:agent_panel)).to include('enabled' => true, 'funnel_enabled' => true)
      expect(setting.section(:funnel_board)).to include('enabled' => true, 'lost_label' => 'no-interesado')
      expect(setting.section(:post_sale)).to include('enabled' => true, 'trigger_label' => 'vendido')
    end

    it 'keeps the configured lost label and its legacy aliases' do
      setting.merge_raw_config('labels' => { 'lost' => 'noquierenada', 'lost_legacy' => ['venta-perdida'] })
      setting.update_module(:sales_panel, funnel_board_enabled: true)

      expect(setting.section(:funnel_board)['lost_label']).to eq('noquierenada')
      expect(setting.lost_labels).to eq(%w[venta-perdida noquierenada])
    end
  end

  describe '#feature_enabled?' do
    it 'maps the old feature names to the new modules' do
      setting.update_module(:sales_panel, enabled: true, funnel_board_enabled: true)
      setting.update_module(:follow_ups, enabled: true)

      expect(setting.feature_enabled?(:agent_panel)).to be(true)
      expect(setting.feature_enabled?(:funnel_board)).to be(true)
      expect(setting.feature_enabled?(:follow_up)).to be(true)
      expect(setting.feature_enabled?(:post_sale)).to be(false)
    end
  end

  describe '#follow_up_signature' do
    it 'uses the configured alias' do
      setting.update_module(:follow_ups, aliases: [{ 'name' => 'Ana Gómez', 'alias' => 'Ani' }])

      expect(setting.follow_up_signature('ana gómez')).to eq('Ani')
      expect(setting.follow_up_signature('Otra Persona')).to eq('Otra Persona')
    end
  end

  describe '#label_outcome' do
    it 'returns won and lost from the configured labels' do
      setting.update_module(:sales_panel, funnel_board_enabled: true)

      expect(setting.label_outcome(['vendido'])).to eq('won')
      expect(setting.label_outcome(['no-interesado'])).to eq('lost')
      expect(setting.label_outcome(['otra'])).to be_nil
    end
  end

  describe 'scopes' do
    it 'selects the accounts with the module enabled' do
      enabled = described_class.for(create(:account))
      enabled.update_module(:follow_ups, enabled: true)
      enabled.save!

      other = described_class.for(create(:account))
      other.update_module(:follow_ups, enabled: false)
      other.save!

      expect(described_class.with_follow_ups_enabled).to contain_exactly(enabled)
    end
  end
end
