class T8t::MarketingTemplates::VariableParser
  PLACEHOLDER = /\{\{([^{}]*)\}\}/
  POSITIONAL_FORMAT = /\A[1-9]\d*\z/
  NAMED_FORMAT = /\A[a-z][a-z0-9_]*\z/

  def initialize(text:, format:, examples:)
    @text = text.to_s
    @format = format.to_s == 'named' ? 'named' : 'positional'
    @examples = (examples || {}).to_h.transform_keys(&:to_s)
  end

  def variables
    @variables ||= @text.scan(PLACEHOLDER).flatten.uniq
  end

  def errors
    @errors ||= build_errors
  end

  def body_example
    return if variables.empty?

    if named?
      { 'body_text_named_params' => variables.map { |name| { 'param_name' => name, 'example' => example_for(name) } } }
    else
      { 'body_text' => [variables.map { |name| example_for(name) }] }
    end
  end

  private

  def build_errors
    [braces_error, variable_format_error, positional_order_error, edge_parameter_error, examples_error].compact
  end

  def braces_error
    missing_braces_error if malformed_braces?
  end

  def variable_format_error
    format_error if variables.any? { |name| !valid_variable?(name) }
  end

  def positional_order_error
    order_error if positional? && ordered_variables != expected_positional_variables
  end

  def edge_parameter_error
    edge_error if edge_parameter?
  end

  def examples_error
    missing = variables.reject { |name| example_for(name).present? }
    return if missing.empty?

    I18n.t('t8t.marketing_templates.errors.examples_required', variables: missing.join(', '))
  end

  def malformed_braces?
    remainder = @text.gsub(PLACEHOLDER, '')
    remainder.include?('{{') || remainder.include?('}}')
  end

  def missing_braces_error
    I18n.t('t8t.marketing_templates.errors.variable_braces')
  end

  def format_error
    I18n.t('t8t.marketing_templates.errors.variable_format', format: variable_format_help)
  end

  def variable_format_help
    named? ? I18n.t('t8t.marketing_templates.errors.variable_format_named') : I18n.t('t8t.marketing_templates.errors.variable_format_positional')
  end

  def order_error
    I18n.t('t8t.marketing_templates.errors.variable_order')
  end

  def edge_error
    I18n.t('t8t.marketing_templates.errors.variable_edge')
  end

  def ordered_variables
    @text.scan(PLACEHOLDER).flatten.uniq
  end

  def expected_positional_variables
    (1..variables.size).map(&:to_s)
  end

  def edge_parameter?
    @text.start_with?('{{') || @text.end_with?('}}')
  end

  def valid_variable?(name)
    named? ? NAMED_FORMAT.match?(name) : POSITIONAL_FORMAT.match?(name)
  end

  def example_for(name)
    @examples[name].to_s.strip
  end

  def named?
    @format == 'named'
  end

  def positional?
    !named?
  end
end
