class T8t::StartedConversations::Pricing
  DEFAULTS = {
    'currency' => 'USD',
    'marketing_message_cost' => 0.0618,
    'utility_message_cost' => 0.026,
    'authentication_message_cost' => 0.026,
    'service_message_cost' => 0.026,
    'free_service_messages_per_month' => 1000
  }.freeze

  def initialize(config)
    @config = config || {}
  end

  def currency
    @config['currency'].to_s.strip.upcase.presence || DEFAULTS['currency']
  end

  def free_service_messages
    @free_service_messages ||= begin
      value = @config['free_service_messages_per_month']
      value.to_s.strip.empty? ? DEFAULTS['free_service_messages_per_month'] : [value.to_i, 0].max
    end
  end

  def costs_for(messages)
    costs = {
      marketing: cost_for(messages[:marketing], :marketing_message_cost),
      utility: cost_for(messages[:utility], :utility_message_cost),
      authentication: cost_for(messages[:authentication], :authentication_message_cost),
      service: cost_for(messages[:service_billable], :service_message_cost)
    }
    costs.merge(total: costs.values.sum).transform_values { |value| value.round(4).to_f }
  end

  def as_json
    {
      currency: currency,
      market: 'Argentina',
      effective_date: '2026-10-01',
      marketing_message_cost: price(:marketing_message_cost).to_f,
      utility_message_cost: price(:utility_message_cost).to_f,
      authentication_message_cost: price(:authentication_message_cost).to_f,
      service_message_cost: price(:service_message_cost).to_f,
      free_service_messages_per_month: free_service_messages
    }
  end

  private

  def cost_for(count, key)
    money(count * price(key))
  end

  def price(key)
    @prices ||= {}
    @prices[key] ||= begin
      config_key = key.to_s
      value = @config[config_key]
      number = value.to_s.strip.empty? ? DEFAULTS[config_key].to_f : value.to_f
      number.negative? ? BigDecimal(DEFAULTS[config_key].to_s) : BigDecimal(number.to_s)
    end
  end

  def money(value)
    value.to_d
  end
end
