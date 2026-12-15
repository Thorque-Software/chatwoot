require 'rails_helper'

RSpec.describe T8t::ConfigMigration do
  subject(:migrated) { described_class.new(legacy_config).perform }

  let(:legacy_config) do
    {
      'timezone' => 'America/Argentina/Buenos_Aires',
      'agent_panel' => {
        'enabled' => true,
        'seller_ids' => [4, 5],
        'lookback_days' => 7,
        'funnel_enabled' => true,
        'response_hours' => 4,
        'agents_see_only_own' => true,
        'hide_native_reports' => true,
        'balanced_assignment_enabled' => false
      },
      'follow_up' => {
        'enabled' => true,
        'aliases' => [{ 'name' => 'Ana Gómez', 'alias' => 'Ani' }]
      },
      'post_sale' => {
        'enabled' => true,
        'trigger_label' => 'vendido',
        'send_hour_local' => 10,
        'skip_sundays' => true,
        'stages' => {
          'd1' => { 'days' => 1, 'template' => 'postventa_d1', 'free_text' => 'ignored' },
          'd7' => { 'days' => 7, 'template' => 'postventa_d7' },
          'd30' => { 'days' => 30, 'template' => 'postventa_d30' }
        },
        'delivery_timeout_hours' => 6,
        'alert_user_ids' => [4, 5],
        'alert_email' => false
      },
      'funnel_board' => {
        'enabled' => true,
        'abandon_hours' => 24,
        'lost_label' => 'noquierenada',
        'repurchase_label' => 'recompra',
        'info_labels' => [{ 'label' => 'cotizado', 'enabled' => true }],
        'inboxes' => [{ 'id' => 2, 'name' => 'WhatsApp' }],
        'window_nudge' => {
          'enabled' => false,
          'text' => 'Hola',
          'morning_time' => '08:30',
          'evening_time' => '19:00',
          'skip_sundays' => true,
          'margin_minutes' => 30,
          'skip_labels' => ['seguimiento']
        }
      },
      'ads_attribution' => { 'enabled' => true },
      'email_marketing' => { 'enabled' => false, 'max_per_hour' => 100, 'max_per_day' => 400, 'footer_html' => '' }
    }
  end

  it 'keeps the account timezone' do
    expect(migrated['timezone']).to eq('America/Argentina/Buenos_Aires')
  end

  describe 'labels' do
    it 'maps the T8t lost label and keeps the historical one' do
      expect(migrated['labels']).to include(
        'won' => 'vendido',
        'lost' => 'noquierenada',
        'lost_legacy' => ['venta-perdida'],
        'repurchase' => 'recompra'
      )
    end

    it 'uses the T8t lost default for an empty legacy config' do
      labels = described_class.new({}).perform['labels']

      expect(labels['lost']).to eq('noquierenada')
    end

    it 'does not duplicate the historical label when it is already the lost label' do
      labels = described_class.new(legacy_config.deep_merge('funnel_board' => { 'lost_label' => 'venta-perdida' })).perform['labels']

      expect(labels['lost']).to eq('venta-perdida')
      expect(labels['lost_legacy']).to eq([])
    end
  end

  describe 'sales panel' do
    it 'moves the agent panel and funnel board flags' do
      panel = migrated['modules']['sales_panel']

      expect(panel).to include(
        'enabled' => true,
        'funnel_enabled' => true,
        'funnel_board_enabled' => true,
        'abandon_hours' => 24,
        'legacy_balanced_assignment' => false
      )
      expect(panel['seller_ids']).to eq([4, 5])
      expect(panel['inboxes']).to eq([{ 'id' => 2, 'name' => 'WhatsApp' }])
    end
  end

  describe 'post-sale' do
    it 'keeps the stages and drops the free text' do
      post_sale = migrated['modules']['post_sale']

      expect(post_sale['stages']['d1']).to eq('days' => 1, 'template' => 'postventa_d1')
      expect(post_sale['stages']['d1']).not_to have_key('free_text')
      expect(post_sale).not_to have_key('trigger_label')
    end

    it 'moves the T8t rubros into configuration' do
      expect(migrated['modules']['post_sale']['rubros'].pluck('label')).to eq(%w[bici aparatosgim])
    end
  end

  describe 'follow-ups and window nudge' do
    it 'moves the follow-up aliases' do
      expect(migrated['modules']['follow_ups']).to include(
        'enabled' => true,
        'aliases' => [{ 'name' => 'Ana Gómez', 'alias' => 'Ani' }]
      )
    end

    it 'moves the window nudge config' do
      expect(migrated['modules']['window_nudge']).to include(
        'enabled' => false,
        'text' => 'Hola',
        'skip_labels' => ['seguimiento']
      )
    end
  end

  describe 'remaining modules' do
    it 'moves ads attribution and email marketing' do
      expect(migrated['modules']['ads_attribution']).to eq('enabled' => true)
      expect(migrated['modules']['email_marketing']).to include('enabled' => false, 'max_per_hour' => 100)
      expect(migrated['modules']['unread_tab']).to eq('enabled' => false)
      expect(migrated['modules']['new_message_notifications']).to eq(
        'enabled' => false, 'inbox_ids' => [], 'show_preview' => true
      )
      expect(migrated['modules']['reception_bot']).to include(
        'enabled' => false, 'inbox_ids' => [], 'debounce_seconds' => 8, 'locality_timeout_minutes' => 30
      )
      expect(migrated['modules']['marketing_templates']).to eq('enabled' => false)
      expect(migrated['modules']['started_conversations']).to include(
        'enabled' => false, 'inbox_ids' => [], 'free_service_messages_per_month' => 1000
      )
    end
  end

  describe 'legacy defaults' do
    subject(:migrated) { described_class.new({}).perform }

    it 'keeps the T8t post-sale templates when the stored config is partial' do
      expect(migrated.dig('modules', 'post_sale', 'stages', 'd1', 'template')).to eq('postventa_d1')
      expect(migrated.dig('modules', 'post_sale', 'stages', 'd7', 'template')).to eq('postventa_d7')
      expect(migrated.dig('modules', 'post_sale', 'stages', 'd30', 'template')).to eq('postventa_d30')
    end

    it 'keeps the T8t seller aliases' do
      expect(migrated.dig('modules', 'follow_ups', 'aliases').map { |alias_item| alias_item['alias'] }).to eq(%w[Juli Marcos])
    end
  end
end
