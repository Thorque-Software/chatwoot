class T8t::MarketingTemplates::CreateService
  def initialize(channel:, params:)
    @channel = channel
    @params = params
  end

  def perform
    result = T8t::MarketingTemplates::TemplateBuilder.new(@params).perform
    raise T8t::MarketingTemplates::Error.new('invalid', errors: result[:errors]) if result[:errors].any?

    payload = result[:payload]
    response = T8t::MarketingTemplates::MetaApi.new(@channel).create(payload)
    template = local_template(payload, response)
    sync_quietly
    ensure_local_template(template)
    template.slice('id', 'name', 'language', 'status', 'category', 'parameter_format')
  end

  private

  def local_template(payload, response)
    {
      'id' => response['id'].to_s,
      'name' => payload['name'],
      'language' => payload['language'],
      'status' => (response['status'].presence || 'PENDING').to_s.upcase,
      'category' => T8t::MarketingTemplates::TemplateBuilder::CATEGORY,
      'parameter_format' => payload['parameter_format'].upcase,
      'components' => payload['components'],
      'rejected_reason' => 'NONE'
    }
  end

  def sync_quietly
    @channel.sync_templates
  rescue StandardError => e
    Rails.logger.warn("[T8T][MARKETING_TEMPLATES] No se pudo sincronizar después de crear: #{e.message}")
  end

  def ensure_local_template(template)
    templates = Array(@channel.message_templates)
    return if templates.any? { |item| same_template?(item, template) }

    # rubocop:disable Rails/SkipsModelValidations
    @channel.update_column(:message_templates, templates + [template])
    # rubocop:enable Rails/SkipsModelValidations
  end

  def same_template?(item, template)
    (item['id'].present? && item['id'].to_s == template['id']) ||
      (item['name'] == template['name'] && item['language'].to_s.casecmp?(template['language'].to_s))
  end
end
