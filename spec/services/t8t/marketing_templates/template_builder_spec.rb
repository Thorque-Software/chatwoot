require 'rails_helper'

RSpec.describe T8t::MarketingTemplates::TemplateBuilder do
  def build(overrides = {})
    described_class.new({
      name: 'promo_verano',
      language: 'es_AR',
      parameter_format: 'named',
      header_text: 'Oferta de verano',
      body_text: 'Hola {{nombre}}, aprovechá {{descuento}} en tu próxima compra.',
      footer_text: 'Respondé BAJA para no recibir más mensajes',
      examples: { nombre: 'Ana', descuento: '20%' },
      buttons: [
        { type: 'QUICK_REPLY', text: 'Quiero' },
        { type: 'URL', text: 'Ver tienda', url: 'https://example.com/promo' },
        { type: 'PHONE_NUMBER', text: 'Llamar', phone_number: '15550051310' },
        { type: 'COPY_CODE', example: 'PROMO20' }
      ]
    }.merge(overrides)).perform
  end

  it 'builds a Marketing payload with Meta components and examples' do
    result = build

    expect(result[:errors]).to be_empty
    payload = result[:payload]
    expect(payload).to include(
      'name' => 'promo_verano',
      'language' => 'es_AR',
      'category' => 'MARKETING',
      'parameter_format' => 'named'
    )
    header, body, footer, buttons = payload['components']
    expect(header).to eq('type' => 'HEADER', 'format' => 'TEXT', 'text' => 'Oferta de verano')
    expect(body).to include(
      'type' => 'BODY',
      'text' => 'Hola {{nombre}}, aprovechá {{descuento}} en tu próxima compra.',
      'example' => {
        'body_text_named_params' => [
          { 'param_name' => 'nombre', 'example' => 'Ana' },
          { 'param_name' => 'descuento', 'example' => '20%' }
        ]
      }
    )
    expect(footer).to eq('type' => 'FOOTER', 'text' => 'Respondé BAJA para no recibir más mensajes')
    expect(buttons).to eq(
      'type' => 'BUTTONS',
      'buttons' => [
        { 'type' => 'QUICK_REPLY', 'text' => 'Quiero' },
        { 'type' => 'URL', 'text' => 'Ver tienda', 'url' => 'https://example.com/promo' },
        { 'type' => 'PHONE_NUMBER', 'text' => 'Llamar', 'phone_number' => '15550051310' },
        { 'type' => 'COPY_CODE', 'example' => 'PROMO20' }
      ]
    )
  end

  it 'builds positional examples and URL button variables' do
    result = build(
      parameter_format: 'positional',
      header_text: '',
      body_text: 'Tenés {{1}} nuevos y {{2}} usados.',
      examples: { '1' => 'tres', '2' => 'dos' },
      footer_text: '',
      buttons: [{ type: 'URL', text: 'Ver', url: 'https://example.com/promo/{{1}}', example: 'verano' }]
    )

    expect(result[:errors]).to be_empty
    body = result[:payload]['components'].find { |item| item['type'] == 'BODY' }
    expect(body['example']).to eq('body_text' => [%w[tres dos]])
    button = result[:payload]['components'].last['buttons'].first
    expect(button).to eq('type' => 'URL', 'text' => 'Ver', 'url' => 'https://example.com/promo/{{1}}', 'example' => ['verano'])
  end

  it 'rejects invalid names, body variables and missing examples' do
    result = build(
      name: 'Promo Verano',
      body_text: '{{nombre}} Hola {{otro',
      examples: {}
    )

    expect(result[:payload]).to be_nil
    expect(result[:errors]).to include(I18n.t('t8t.marketing_templates.errors.name_invalid'))
    expect(result[:errors]).to include(I18n.t('t8t.marketing_templates.errors.variable_braces'))
    expect(result[:errors]).to include(I18n.t('t8t.marketing_templates.errors.variable_edge'))
    expect(result[:errors]).to include(I18n.t('t8t.marketing_templates.errors.examples_required', variables: 'nombre'))
  end

  it 'rejects non consecutive positional variables and variables in header or footer' do
    result = build(
      parameter_format: 'positional',
      header_text: 'Hola {{1}}',
      body_text: 'Hola {{1}} y {{3}}',
      footer_text: 'Pie {{2}}',
      examples: { '1' => 'uno', '3' => 'tres' }
    )

    expect(result[:errors]).to include(I18n.t('t8t.marketing_templates.errors.header_variables'))
    expect(result[:errors]).to include(I18n.t('t8t.marketing_templates.errors.footer_variables'))
    expect(result[:errors]).to include(I18n.t('t8t.marketing_templates.errors.variable_order'))
  end

  it 'validates Meta button limits and grouping' do
    result = build(
      body_text: 'Un texto sin variables',
      examples: {},
      buttons: [
        { type: 'QUICK_REPLY', text: 'Uno' },
        { type: 'URL', text: 'Dos', url: 'https://example.com' },
        { type: 'QUICK_REPLY', text: 'Tres' },
        { type: 'URL', text: 'Cuatro', url: 'https://example.com/2' },
        { type: 'URL', text: 'Cinco', url: 'https://example.com/3' }
      ]
    )

    expect(result[:errors]).to include(I18n.t('t8t.marketing_templates.errors.buttons_grouping'))
    expect(result[:errors]).to include(
      I18n.t('t8t.marketing_templates.errors.buttons_type_limit', type: I18n.t('t8t.marketing_templates.button_types.url'), max: 2)
    )
  end

  it 'rejects URL variables with named parameters and invalid URLs' do
    result = build(
      body_text: 'Un texto sin variables',
      examples: {},
      buttons: [
        { type: 'URL', text: 'Ver', url: 'https://example.com/{{promo}}', example: 'verano' },
        { type: 'URL', text: 'Otro', url: 'ftp://example.com' }
      ]
    )

    expect(result[:errors]).to include(I18n.t('t8t.marketing_templates.errors.button_url_variables'))
    expect(result[:errors]).to include(I18n.t('t8t.marketing_templates.errors.button_url_invalid'))
  end
end
