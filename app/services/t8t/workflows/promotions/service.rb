# Responde links de promociones publicadas cuando el cliente las pide. La IA
# interpreta el mensaje y redacta la respuesta; los links siempre salen del
# catálogo de WordPress filtrado por status=publish.
class T8t::Workflows::Promotions::Service
  def initialize(conversation:, message:, config:, ai_service: nil, catalog: nil)
    @conversation = conversation
    @message = message
    @config = config
    @ai = ai_service || T8t::Workflows::Promotions::AiService.new(conversation: conversation, config: config)
    @catalog = catalog || T8t::Workflows::Promotions::Catalog.new(config)
  end

  def reply
    return unless @config.promotions_enabled?

    text = @message.content.to_s.strip
    return if text.blank?

    intent = @ai.detect_promotion_request(text)
    return unless promotion_requested?(intent)

    promotions_for(text, intent[:query].to_s.strip)
  rescue StandardError => e
    Rails.logger.warn "T8t workflows promotions: #{e.class} #{e.message}"
    nil
  end

  private

  def promotion_requested?(intent)
    intent.present? && intent[:asks_promotions]
  end

  def promotions_for(text, query)
    return general_reply if query.blank?

    promotions = @catalog.search(query)
    return general_reply if promotions.empty?

    compose_reply(text, promotions) || general_reply
  end

  def compose_reply(text, promotions)
    general_url = @config.promotion_general_url
    allowed_links = promotions.pluck(:link) + [general_url].compact
    ai_reply = @ai.compose_reply(text: text, promotions: promotions, general_url: general_url)
    return ai_reply if valid_reply?(ai_reply, allowed_links)

    default_reply(promotions)
  end

  def valid_reply?(reply, allowed_links)
    return false if reply.blank?

    urls = reply.to_s.scan(%r{https?://[^\s<>"']+}).map { |url| url.sub(/[.,;:!?)\]]+\z/, '') }
    urls.any? && urls.all? { |url| allowed_links.include?(url) }
  end

  def default_reply(promotions)
    intro = @config.promotion_message('intro').presence || 'Estas son las promociones que encontré:'
    lines = promotions.first(@config.promotion_max_results).map { |promo| "• #{promo[:title]}\n#{promo[:link]}" }
    "#{intro}\n\n#{lines.join("\n\n")}"
  end

  def general_reply
    url = @config.promotion_general_url
    return if url.blank?

    intro = @config.promotion_message('empty').presence || 'Podés ver todas las promociones vigentes acá:'
    "#{intro}\n#{url}"
  end
end
