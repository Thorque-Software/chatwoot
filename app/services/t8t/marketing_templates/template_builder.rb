class T8t::MarketingTemplates::TemplateBuilder
  CATEGORY = 'MARKETING'.freeze
  NAME_FORMAT = /\A[a-z0-9_]+\z/
  LANGUAGE_FORMAT = /\A[a-z]{2,3}(?:_[A-Za-z0-9]{2,8})?\z/
  PARAMETER_FORMATS = %w[positional named].freeze
  MAX_NAME = 512
  MAX_HEADER = 60
  MAX_BODY = 1024
  MAX_FOOTER = 60

  def initialize(params)
    @params = params.respond_to?(:to_h) ? params.to_h.deep_stringify_keys : {}
    @errors = []
  end

  def perform
    fields = build_fields
    components = build_components(fields)
    payload = {
      'name' => fields[:name],
      'language' => fields[:language],
      'category' => CATEGORY,
      'parameter_format' => fields[:parameter_format],
      'components' => components
    }
    { payload: @errors.empty? ? payload : nil, errors: @errors }
  end

  private

  def build_fields
    name = validate_name
    language = validate_language
    format = validate_parameter_format
    @body_parser = T8t::MarketingTemplates::VariableParser.new(
      text: @params['body_text'].to_s.strip, format: format, examples: @params['examples']
    )
    @errors.concat(@body_parser.errors)
    validate_body
    {
      name: name, language: language, parameter_format: format,
      header_text: validate_optional_text('header_text', 'header', MAX_HEADER),
      footer_text: validate_optional_text('footer_text', 'footer', MAX_FOOTER),
      body_text: @params['body_text'].to_s.strip
    }
  end

  def validate_name
    name = @params['name'].to_s.strip
    if name.blank?
      add_error('name_required')
    elsif name.length > MAX_NAME
      add_error('name_too_long', max: MAX_NAME)
    elsif !NAME_FORMAT.match?(name)
      add_error('name_invalid')
    end
    name
  end

  def validate_language
    language = @params['language'].to_s.strip
    add_error('language_invalid') unless LANGUAGE_FORMAT.match?(language)
    language
  end

  def validate_parameter_format
    format = @params['parameter_format'].to_s.downcase.presence || 'positional'
    return format if PARAMETER_FORMATS.include?(format)

    add_error('parameter_format_invalid')
    'positional'
  end

  def validate_body
    body = @params['body_text'].to_s.strip
    if body.blank?
      add_error('body_required')
    elsif body.length > MAX_BODY
      add_error('body_too_long', max: MAX_BODY)
    end
  end

  def validate_optional_text(key, field, max)
    text = @params[key].to_s.strip
    add_error("#{field}_too_long", max: max) if text.length > max
    add_error("#{field}_variables") if text.match?(/\{\{|\}\}/)
    text
  end

  def build_components(fields)
    components = []
    components << header_component(fields[:header_text]) if fields[:header_text].present?
    components << body_component(fields[:body_text])
    components << { 'type' => 'FOOTER', 'text' => fields[:footer_text] } if fields[:footer_text].present?
    buttons = T8t::MarketingTemplates::ButtonBuilder.new(
      buttons: @params['buttons'], format: fields[:parameter_format]
    ).perform
    @errors.concat(buttons[:errors])
    components << { 'type' => 'BUTTONS', 'buttons' => buttons[:buttons] } if buttons[:buttons].present?
    components
  end

  def header_component(text)
    { 'type' => 'HEADER', 'format' => 'TEXT', 'text' => text }
  end

  def body_component(text)
    component = { 'type' => 'BODY', 'text' => text }
    example = @body_parser.body_example
    component['example'] = example if example.present?
    component
  end

  def add_error(key, **)
    @errors << I18n.t("t8t.marketing_templates.errors.#{key}", **)
  end
end
