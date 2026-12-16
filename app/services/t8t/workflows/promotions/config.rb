class T8t::Workflows::Promotions::Config
  def initialize(config)
    @config = (config || {}).deep_stringify_keys
  end

  def promotions
    @config
  end

  def promotions_enabled?
    @config.fetch('enabled', true) != false
  end

  def promotion_endpoint
    @config['endpoint'].to_s.strip
  end

  def promotion_general_url
    @config['general_url'].to_s.strip
  end

  def promotion_max_results
    number = @config['max_results'].to_i
    number.positive? ? number : 3
  end

  def promotion_timeout
    number = @config['timeout_seconds'].to_i
    number.positive? ? number : 8
  end

  def promotion_ai_model
    @config['ai_model'].to_s.strip.presence
  end

  def promotion_message(key)
    messages = @config['messages'].is_a?(Hash) ? @config['messages'] : {}
    messages[key.to_s].to_s
  end
end
