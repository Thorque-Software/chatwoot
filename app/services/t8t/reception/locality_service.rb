class T8t::Reception::LocalityService
  INVALID_WORDS = %w[hola buenas buenos consulta consultar precio precios cuanto cuánto info informacion información
                     disponible stock horario horarios promo promos promocion promoción promociones oferta ofertas
                     descuento descuentos link links].freeze

  def initialize(conversation:, config: T8t::Reception::Config.new(conversation))
    @conversation = conversation
    @config = config
  end

  def stored?
    @conversation.contact.custom_attributes.any? do |key, value|
      key.to_s.downcase.include?('localidad') && value.present?
    end
  end

  def pending?
    Redis::Alfred.get(T8t::Reception::Keys.pending_locality(@conversation)).present?
  rescue StandardError => e
    Rails.logger.warn "T8t reception locality: #{e.class} #{e.message}"
    false
  end

  def mark_pending!
    Redis::Alfred.setex(T8t::Reception::Keys.pending_locality(@conversation), '1', 24.hours.to_i)
  rescue StandardError => e
    Rails.logger.warn "T8t reception locality: #{e.class} #{e.message}"
  end

  def clear_pending!
    Redis::Alfred.delete(T8t::Reception::Keys.pending_locality(@conversation))
  rescue StandardError => e
    Rails.logger.warn "T8t reception locality: #{e.class} #{e.message}"
  end

  def save_from_text(text)
    locality = parse(text)
    return if locality.blank?

    contact = @conversation.contact
    contact.custom_attributes = contact.custom_attributes.merge(@config.locality_attribute => locality)
    contact.save!
  end

  private

  def parse(text)
    value = text.to_s.strip
    return unless plausible?(value)

    value.gsub(/\s+/, ' ')
  end

  def plausible?(value)
    return false if value.blank? || value.length > 60
    return false if value.include?('?') || value.include?('¿')
    return false unless value.match?(/[[:alpha:]]/)

    value.downcase.split(/\W+/).none? { |word| INVALID_WORDS.include?(word) }
  end
end
