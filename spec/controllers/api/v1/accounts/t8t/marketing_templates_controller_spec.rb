require 'rails_helper'

RSpec.describe 'Api::V1::Accounts::T8t::MarketingTemplatesController', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:channel) do
    create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false,
                              validate_provider_config: false)
  end
  let(:inbox) { channel.inbox }
  let(:base) { "/api/v1/accounts/#{account.id}/t8t/marketing_templates" }
  let(:marketing_template) do
    {
      'id' => '1', 'name' => 'promo_verano', 'language' => 'es_AR', 'status' => 'APPROVED', 'category' => 'MARKETING',
      'parameter_format' => 'NAMED', 'components' => [{ 'type' => 'BODY', 'text' => 'Hola {{nombre}}' }]
    }
  end
  let(:utility_template) do
    { 'id' => '2', 'name' => 'aviso', 'language' => 'es_AR', 'status' => 'APPROVED', 'category' => 'UTILITY',
      'components' => [{ 'type' => 'BODY', 'text' => 'Aviso' }] }
  end
  let(:create_params) do
    {
      inbox_id: inbox.id, name: 'promo_nueva', language: 'es_AR', parameter_format: 'named',
      header_text: 'Promo', body_text: 'Hola {{nombre}}, mirá esto', footer_text: 'Respondé BAJA',
      examples: { nombre: 'Ana' }, buttons: [{ type: 'QUICK_REPLY', text: 'Quiero' }]
    }
  end
  let(:post_url) { 'https://graph.facebook.com/v22.0/123456789/message_templates' }
  let(:get_url) { %r{https://graph.facebook.com/v14.0/123456789/message_templates} }
  let(:json_headers) { { 'Content-Type' => 'application/json' } }

  def enable_module!
    T8t::AccountConfig.for(account).update_module(:marketing_templates, enabled: true).save!
  end

  before do
    # rubocop:disable Rails/SkipsModelValidations
    channel.update_columns(message_templates: [marketing_template, utility_template])
    # rubocop:enable Rails/SkipsModelValidations
  end

  describe 'GET /t8t/marketing_templates' do
    it 'requires the module to be enabled' do
      get base, headers: admin.create_new_auth_token

      expect(response).to have_http_status(:forbidden)
    end

    it 'lists only Marketing templates of WhatsApp Cloud API inboxes to an agent' do
      enable_module!

      get base, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['can_manage']).to be(false)
      inbox_payload = response.parsed_body['inboxes'].sole
      expect(inbox_payload).to include('id' => inbox.id, 'name' => inbox.name)
      expect(inbox_payload['templates'].pluck('name')).to eq(['promo_verano'])
    end
  end

  describe 'POST /t8t/marketing_templates' do
    before do
      enable_module!
      created = marketing_template.merge('id' => '3', 'name' => 'promo_nueva', 'status' => 'PENDING')
      stub_request(:post, post_url).to_return(status: 200, headers: json_headers, body: { id: '3', status: 'PENDING' }.to_json)
      stub_request(:get, get_url).to_return(status: 200, headers: json_headers, body: { data: [marketing_template, created] }.to_json)
    end

    it 'is restricted to administrators' do
      post base, params: create_params, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it 'creates a Marketing template in Meta and returns the refreshed inbox' do
      post base, params: create_params, headers: admin.create_new_auth_token, as: :json

      expect(response).to have_http_status(:created)
      expect(response.parsed_body['template']).to include(
        'name' => 'promo_nueva', 'language' => 'es_AR', 'status' => 'PENDING', 'category' => 'MARKETING'
      )
      expect(response.parsed_body['inbox']['templates'].pluck('name')).to include('promo_nueva')
      expect(
        a_request(:post, post_url).with do |request|
          body = JSON.parse(request.body)
          body['name'] == 'promo_nueva' && body['category'] == 'MARKETING' && body['components'].size == 4
        end
      ).to have_been_made.once
    end

    it 'returns validation errors without creating the template' do
      post base, params: create_params.merge(name: 'Nombre inválido'), headers: admin.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['errors']).to include(I18n.t('t8t.marketing_templates.errors.name_invalid'))
      expect(a_request(:post, post_url)).not_to have_been_made
    end

    it 'rejects inboxes that are not WhatsApp Cloud API' do
      other_channel = create(:channel_whatsapp, account: account, provider: 'default', sync_templates: false,
                                                validate_provider_config: false)

      post base, params: create_params.merge(inbox_id: other_channel.inbox.id), headers: admin.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['errors']).to include(I18n.t('t8t.marketing_templates.errors.not_cloud'))
    end
  end

  describe 'POST /t8t/marketing_templates/sync' do
    before { enable_module! }

    it 'refreshes the templates from Meta' do
      synced = marketing_template.merge('id' => '3', 'name' => 'promo_nueva', 'status' => 'APPROVED')
      stub_request(:get, get_url).to_return(status: 200, headers: json_headers, body: { data: [synced] }.to_json)

      post "#{base}/sync", params: { inbox_id: inbox.id }, headers: admin.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(response.parsed_body.dig('inbox', 'templates').pluck('name')).to eq(['promo_nueva'])
    end
  end
end
