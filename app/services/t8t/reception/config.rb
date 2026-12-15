class T8t::Reception::Config
  def initialize(conversation)
    @conversation = conversation
    @setting = T8t::Setting.for(conversation.account)
  end

  def module_config
    @setting.module_config(:reception_bot)
  end

  def enabled?
    module_config['enabled'] == true && inbox_selected?
  end

  def inbox_selected?
    ids = Array(module_config['inbox_ids']).map(&:to_i)
    ids.empty? || ids.include?(@conversation.inbox_id)
  end

  def timezone
    ActiveSupport::TimeZone[@setting.timezone] || ActiveSupport::TimeZone['America/Argentina/Buenos_Aires']
  end

  def debounce_seconds
    duration(module_config['debounce_seconds'], 8).seconds
  end

  def locality_timeout
    duration(module_config['locality_timeout_minutes'], 30).minutes
  end

  def locality_attribute
    module_config['locality_attribute'].presence || 'localidad'
  end

  def message(key)
    module_config.dig('messages', key.to_s).to_s
  end

  def schedule
    module_config['schedule'] || {}
  end

  def sellers
    Array(module_config['sellers']).select { |seller| seller['id'].present? }
  end

  def rubros
    Array(module_config['rubros']).select { |rubro| rubro['label'].present? && Array(rubro['keywords']).any? }
  end

  def promotions
    value = module_config['promotions']
    value.is_a?(Hash) ? value : {}
  end

  def promotions_enabled?
    promotions['enabled'] == true
  end

  def promotion_endpoint
    promotions['endpoint'].to_s.strip
  end

  def promotion_general_url
    promotions['general_url'].to_s.strip
  end

  def promotion_max_results
    number = promotions['max_results'].to_i
    number.positive? ? number : 3
  end

  def promotion_timeout
    number = promotions['timeout_seconds'].to_i
    number.positive? ? number : 8
  end

  def promotion_ai_model
    promotions['ai_model'].to_s.strip.presence
  end

  def promotion_message(key)
    promotions.dig('messages', key.to_s).to_s
  end

  private

  def duration(value, default)
    number = value.to_i
    number.positive? ? number : default
  end
end
