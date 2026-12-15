class T8t::MarketingTemplates::ButtonBuilder
  TYPES = %w[QUICK_REPLY URL PHONE_NUMBER COPY_CODE].freeze
  LIMITS = { 'QUICK_REPLY' => 10, 'URL' => 2, 'PHONE_NUMBER' => 1, 'COPY_CODE' => 1 }.freeze

  def initialize(buttons:, format:)
    @buttons = Array(buttons).map { |button| button.respond_to?(:to_h) ? button.to_h.stringify_keys : {} }
    @format = format.to_s
    @errors = []
    @built = []
  end

  def perform
    validate_count
    validate_types
    @buttons.each { |button| @built << build_button(button) }
    validate_limits
    validate_grouping
    { buttons: @built.compact, errors: @errors }
  end

  private

  def validate_count
    add_error('buttons_max') if @buttons.size > 10
  end

  def validate_types
    @buttons.each do |button|
      type = button['type'].to_s.upcase
      add_error('button_type_invalid') unless TYPES.include?(type)
    end
  end

  def build_button(button)
    type = button['type'].to_s.upcase
    text = button['text'].to_s.strip
    case type
    when 'QUICK_REPLY' then build_quick_reply(text)
    when 'URL' then build_url(text, button)
    when 'PHONE_NUMBER' then build_phone(text, button)
    when 'COPY_CODE' then build_copy_code(button)
    end
  end

  def build_quick_reply(text)
    return unless validate_text(text)

    { 'type' => 'QUICK_REPLY', 'text' => text }
  end

  def build_url(text, button)
    return unless validate_text(text)

    url = button['url'].to_s.strip
    result = { 'type' => 'URL', 'text' => text, 'url' => url }
    add_error('button_url_required') if url.blank?
    validate_url_text(url)
    variable = url_placeholder(url)
    return result if variable.nil?

    example = button['example'].to_s.strip
    add_error('button_example_required') if example.blank?
    result['example'] = [example]
    result
  end

  def validate_url_text(url)
    return if url.blank?

    add_error('button_url_too_long') if url.length > 2000
    add_error('button_url_invalid') unless valid_url?(url)
    add_error('button_url_variables') if url_variable_count(url) > 1 || malformed_url_braces?(url)
  end

  def valid_url?(url)
    candidate = url.gsub(/\{\{[^{}]*\}\}/, 'sample')
    uri = URI.parse(candidate)
    %w[http https].include?(uri.scheme) && uri.host.present?
  rescue URI::InvalidURIError
    false
  end

  def url_variable_count(url)
    url.scan(/\{\{[^{}]*\}\}/).size
  end

  def malformed_url_braces?(url)
    remainder = url.gsub(/\{\{[^{}]*\}\}/, '')
    remainder.include?('{{') || remainder.include?('}}')
  end

  def url_placeholder(url)
    match = url.match(/\{\{([^{}]+)\}\}\z/)
    return unless match

    unless @format == 'positional' && match[1] == '1' && url.gsub(match[0], '').exclude?('{{')
      add_error('button_url_variables')
      return
    end

    match[1]
  end

  def build_phone(text, button)
    return unless validate_text(text)

    phone = button['phone_number'].to_s.strip
    add_error('button_phone_required') if phone.blank?
    add_error('button_phone_invalid') unless phone.blank? || phone.match?(/\A\+?[0-9]{5,20}\z/)
    { 'type' => 'PHONE_NUMBER', 'text' => text, 'phone_number' => phone }
  end

  def build_copy_code(button)
    example = button['example'].to_s.strip
    add_error('button_example_required') if example.blank?
    add_error('button_copy_too_long') if example.length > 20
    { 'type' => 'COPY_CODE', 'example' => example }
  end

  def validate_text(text)
    if text.blank?
      add_error('button_text_required')
      return false
    end
    add_error('button_text_too_long') if text.length > 25
    true
  end

  def validate_limits
    count_types.each do |type, count|
      add_error('buttons_type_limit', type: button_type_label(type), max: LIMITS[type]) if count > LIMITS[type]
    end
  end

  def count_types
    @buttons.map { |button| button['type'].to_s.upcase }.tally
  end

  def validate_grouping
    quick = @buttons.map { |button| button['type'].to_s.upcase == 'QUICK_REPLY' }
    transitions = quick.each_cons(2).count { |left, right| left != right }
    add_error('buttons_grouping') if transitions > 1
  end

  def button_type_label(type)
    I18n.t("t8t.marketing_templates.button_types.#{type.downcase}", default: type)
  end

  def add_error(key, **)
    @errors << I18n.t("t8t.marketing_templates.errors.#{key}", **)
  end
end
