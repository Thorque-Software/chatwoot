require 'rails_helper'

RSpec.describe 'Api::V1::Accounts::T8t::FeaturesController', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }

  describe 'GET /api/v1/accounts/{account.id}/t8t/features' do
    it 'returns the panel flags to any user of the account' do
      get "/api/v1/accounts/#{account.id}/t8t/features", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body).to eq(
        'timezone' => 'America/Argentina/Buenos_Aires',
        'agent_panel' => { 'enabled' => false, 'agents_see_only_own' => true, 'hide_native_reports' => false,
                           'funnel_enabled' => false, 'balanced_assignment_enabled' => false, 'seller_ids' => [],
                           'response_hours' => 4, 'lookback_days' => 7 },
        'follow_up' => { 'enabled' => false, 'send_hour' => 10 },
        'funnel_board' => { 'enabled' => false, 'abandon_hours' => 24, 'inboxes' => [],
                            'info_labels' => [{ 'label' => 'cotizado', 'enabled' => true }, { 'label' => 'cuota', 'enabled' => true },
                                              { 'label' => 'turnotaller', 'enabled' => true }] },
        'post_sale' => { 'enabled' => false, 'has_records' => false },
        'unread_tab' => { 'enabled' => false },
        'new_message_notifications' => { 'enabled' => false, 'inbox_ids' => [], 'show_preview' => true },
        'marketing_templates' => { 'enabled' => false },
        'started_conversations' => { 'enabled' => false },
        'send_contacts' => { 'enabled' => false }
      )
    end

    it 'returns the unread tab flag when the module is enabled' do
      T8t::AccountConfig.for(account).update_module(:unread_tab, enabled: true).save!

      get "/api/v1/accounts/#{account.id}/t8t/features", headers: agent.create_new_auth_token

      expect(response.parsed_body['unread_tab']).to eq('enabled' => true)
    end

    it 'returns the new message notifications configuration when the module is enabled' do
      T8t::AccountConfig.for(account).update_module(:new_message_notifications, enabled: true, inbox_ids: [1, 2], show_preview: false).save!

      get "/api/v1/accounts/#{account.id}/t8t/features", headers: agent.create_new_auth_token

      expect(response.parsed_body['new_message_notifications']).to eq(
        'enabled' => true, 'inbox_ids' => [1, 2], 'show_preview' => false
      )
    end

    it 'returns the marketing templates flag when the module is enabled' do
      T8t::AccountConfig.for(account).update_module(:marketing_templates, enabled: true).save!

      get "/api/v1/accounts/#{account.id}/t8t/features", headers: agent.create_new_auth_token

      expect(response.parsed_body['marketing_templates']).to eq('enabled' => true)
    end

    it 'returns the started conversations flag when the module is enabled' do
      T8t::AccountConfig.for(account).update_module(:started_conversations, enabled: true).save!

      get "/api/v1/accounts/#{account.id}/t8t/features", headers: agent.create_new_auth_token

      expect(response.parsed_body['started_conversations']).to eq('enabled' => true)
    end

    it 'returns the send contacts flag when the module is enabled' do
      T8t::AccountConfig.for(account).update_module(:send_contacts, enabled: true).save!

      get "/api/v1/accounts/#{account.id}/t8t/features", headers: agent.create_new_auth_token

      expect(response.parsed_body['send_contacts']).to eq('enabled' => true)
    end

    it 'returns unauthorized for users of another account' do
      get "/api/v1/accounts/#{account.id}/t8t/features", headers: create(:user).create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
