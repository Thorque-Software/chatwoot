class T8t::Workflows::Interpolator
  EXPRESSION = /\{\{\s*([a-zA-Z0-9_.\[\]-]+)\s*\}\}/.freeze

  def initialize(context)
    @context = (context || {}).deep_stringify_keys
  end

  def render(value)
    case value
    when Hash
      value.transform_values { |item| render(item) }
    when Array
      value.map { |item| render(item) }
    when String
      render_string(value)
    else
      value
    end
  end

  def lookup(path)
    path.to_s.split('.').reduce(@context) do |current, key|
      break nil if current.nil?

      if current.is_a?(Hash)
        current[key] || current[key.to_sym]
      elsif current.is_a?(Array) && key.match?(/\A\d+\z/)
        current[key.to_i]
      end
    end
  end

  private

  def render_string(value)
    value.gsub(EXPRESSION) do
      resolved = lookup(Regexp.last_match(1))
      resolved.is_a?(String) || resolved.is_a?(Numeric) ? resolved.to_s : resolved.to_json
    end
  end
end
