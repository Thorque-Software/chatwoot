require 'rails_helper'

RSpec.describe T8t::MarketingTemplates::CreateService do
  let(:account) { create(:account) }
  let(:channel) do
    create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false)
  end
  let(:params) do
    {
      name: 'promo_verano', language: 'es_AR', parameter_format: 'named',
      body_text: 'Hola {{nombre}}, aprovechá la promo.', examples: { nombre: 'Ana' }, buttons: []
    }
  end
  let(:post_url) { 'https://graph.facebook.com/v22.0/123456789/message_templates' }
  let(:get_url) { %r{https://graph.facebook.com/v14.0/123456789/message_templates} }
  let(:json_headers) { { 'Content-Type' => 'application/json' } }

  it 'creates the template in Meta, syncs the inbox and returns the created template' do
    created = {
      'id' => '999', 'name' => 'promo_verano', 'language' => 'es_AR', 'status' => 'PENDING', 'category' => 'MARKETING',
      'parameter_format' => 'NAMED', 'components' => [{ 'type' => 'BODY', 'text' => params[:body_text] }]
    }
    stub_request(:post, post_url).to_return(status: 200, headers: json_headers, body: { id: '999', status: 'PENDING' }.to_json)
    stub_request(:get, get_url).to_return(status: 200, headers: json_headers, body: { data: [created] }.to_json)

    result = described_class.new(channel: channel, params: params).perform

    expect(result).to include('id' => '999', 'name' => 'promo_verano', 'status' => 'PENDING', 'category' => 'MARKETING')
    expect(channel.reload.message_templates.last).to include('name' => 'promo_verano', 'parameter_format' => 'NAMED')
    expect(
      a_request(:post, post_url).with do |request|
        body = JSON.parse(request.body)
        body['category'] == 'MARKETING' &&
          body['parameter_format'] == 'named' &&
          body['components'].first['example'] == { 'body_text_named_params' => [{ 'param_name' => 'nombre', 'example' => 'Ana' }] }
      end
    ).to have_been_made.once
  end

  it 'raises a validation error without calling Meta' do
    error = nil
    begin
      described_class.new(channel: channel, params: params.merge(name: 'Invalid Name')).perform
    rescue T8t::MarketingTemplates::Error => e
      error = e
    end

    expect(error).to be_a(T8t::MarketingTemplates::Error)
    expect(error.status).to eq(:unprocessable_entity)
    expect(error.errors).to include(I18n.t('t8t.marketing_templates.errors.name_invalid'))
    expect(a_request(:post, post_url)).not_to have_been_made
  end

  it 'surfaces the Meta error message' do
    stub_request(:post, post_url).to_return(
      status: 400,
      body: { error: { message: 'Invalid parameter', error_user_msg: 'Template name already exists' } }.to_json
    )

    expect do
      described_class.new(channel: channel, params: params).perform
    end.to raise_error(T8t::MarketingTemplates::Error, /Template name already exists/)
  end
end
