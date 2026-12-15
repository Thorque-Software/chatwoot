class T8t::MarketingTemplates::Error < StandardError
  STATUSES = { 'disabled' => :forbidden, 'not_cloud' => :unprocessable_entity }.freeze

  attr_reader :status, :errors

  def initialize(key, status: nil, errors: nil, message: nil)
    @status = status || STATUSES.fetch(key.to_s, :unprocessable_entity)
    @errors = errors
    super(message || I18n.t("t8t.marketing_templates.errors.#{key}"))
  end
end
