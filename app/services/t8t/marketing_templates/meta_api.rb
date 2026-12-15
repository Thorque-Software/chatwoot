class T8t::MarketingTemplates::MetaApi
  def initialize(channel)
    @channel = channel
  end

  def create(payload)
    validate_credentials
    response = HTTParty.post(templates_url, headers: headers, body: payload.to_json, timeout: 30)
    data = parsed_body(response)
    return data if response.success? && data['error'].blank?

    raise T8t::MarketingTemplates::Error.new('meta_error', message: meta_error_message(response, data))
  rescue T8t::MarketingTemplates::Error
    raise
  rescue StandardError => e
    raise T8t::MarketingTemplates::Error.new('network_error', message: e.message)
  end

  def validate_credentials
    config = @channel.provider_config || {}
    return if config['api_key'].present? && config['business_account_id'].present?

    raise T8t::MarketingTemplates::Error, 'missing_credentials'
  end

  private

  def templates_url
    base = ENV.fetch('WHATSAPP_CLOUD_BASE_URL', 'https://graph.facebook.com')
    version = GlobalConfigService.load('WHATSAPP_API_VERSION', 'v22.0')
    "#{base}/#{version}/#{@channel.provider_config['business_account_id']}/message_templates"
  end

  def headers
    {
      'Authorization' => "Bearer #{@channel.provider_config['api_key']}",
      'Content-Type' => 'application/json'
    }
  end

  def parsed_body(response)
    body = response.parsed_response
    return body if body.is_a?(Hash)

    JSON.parse(response.body.to_s)
  rescue JSON::ParserError
    {}
  end

  def meta_error_message(response, data)
    error = data['error'] || {}
    detail = error['error_user_msg'].presence || error['message'].presence || "HTTP #{response.code}"
    I18n.t('t8t.marketing_templates.errors.meta_error', message: detail)
  end
end
