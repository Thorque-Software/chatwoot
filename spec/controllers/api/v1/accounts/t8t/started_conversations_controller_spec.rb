require 'rails_helper'

RSpec.describe 'Api::V1::Accounts::T8t::StartedConversationsController', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:base) { "/api/v1/accounts/#{account.id}/t8t/started_conversations" }

  def enable_module!
    T8t::AccountConfig.for(account).update_module(:started_conversations, enabled: true).save!
  end

  it 'requires the module to be enabled' do
    get base, params: { since: '2026-12-01', until: '2026-12-31' }, headers: admin.create_new_auth_token

    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body['error']).to eq(I18n.t('t8t.started_conversations.errors.disabled'))
  end

  it 'returns the started conversations report for a user of the account' do
    enable_module!
    inbox = create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false,
                                      validate_provider_config: false).inbox
    T8t::AccountConfig.for(account).update_module(:started_conversations, inbox_ids: [inbox.id]).save!

    get base, params: { since: '2026-12-01', until: '2026-12-31' }, headers: agent.create_new_auth_token

    expect(response).to have_http_status(:success)
    expect(response.parsed_body['since']).to eq('2026-12-01')
    expect(response.parsed_body['timezone']).to eq('America/Argentina/Buenos_Aires')
    expect(response.parsed_body['pricing']).to include(
      'marketing_message_cost' => 0.0618, 'service_message_cost' => 0.026,
      'free_service_messages_per_month' => 1000, 'effective_date' => '2026-10-01'
    )
    expect(response.parsed_body['totals']['conversations']).to eq(0)
    expect(response.parsed_body['by_inbox'].sole).to include('id' => inbox.id)
  end

  it 'rejects invalid date ranges' do
    enable_module!

    get base, params: { since: '2026-12-31', until: '2026-12-01' }, headers: admin.create_new_auth_token

    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body['errors']).to be_present
  end
end
