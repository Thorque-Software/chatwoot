# Usa el modelo configurado en Chatwoot (misma clave que Captain/OpenAI) para
# entender si el cliente pide promociones y redactar la respuesta con los links
# validados que vienen de WordPress.
class T8t::Workflows::Promotions::AiService
  INTENT_PROMPT = <<~PROMPT.freeze
    Sos el asistente de recepción de un comercio. Analizá el mensaje del cliente y devolvé:
    - asks_promotions: true si pide promociones, ofertas, descuentos, promociones de un producto/marca o el link de ofertas; false si es un saludo, una localidad, una consulta general u otro tema.
    - search_query: si pide promociones de algo puntual, un término de 1 a 4 palabras con el producto, marca o rubro (sin "promociones", "ofertas", "link", "tenes", etc.). Si pide promociones en general, dejalo vacío.
    No inventes datos.
  PROMPT

  REPLY_PROMPT = <<~PROMPT.freeze
    Sos el asistente de recepción de un comercio. Respondé en español rioplatense, breve, claro y cordial.
    Usá SOLO las promociones publicadas y el link general que te paso. No inventes promociones, links, precios ni condiciones.
    Si hay promociones, presentá hasta 3 con título y link en líneas separadas. Si no hay, mandá el link general.
    No agregues ningún otro link que no esté en la lista permitida.
  PROMPT

  def initialize(conversation:, config:)
    @conversation = conversation
    @config = config
  end

  def detect_promotion_request(text)
    content = with_chat do |chat|
      chat.with_schema(T8t::Workflows::Promotions::IntentSchema)
          .with_instructions(INTENT_PROMPT)
          .ask("Mensaje del cliente:\n#{text}")
          .content
    end
    parsed = parse_json(content)
    return nil unless parsed.is_a?(Hash)

    {
      asks_promotions: ActiveModel::Type::Boolean.new.cast(parsed['asks_promotions'] || parsed[:asks_promotions]) == true,
      query: (parsed['search_query'] || parsed[:search_query]).to_s.strip.slice(0, 80)
    }
  rescue StandardError => e
    log_error('detect', e)
    nil
  end

  def compose_reply(text:, promotions:, general_url:)
    content = with_chat do |chat|
      chat.with_instructions(REPLY_PROMPT)
          .ask(reply_prompt(text, promotions, general_url))
          .content
    end
    content.to_s.strip.presence
  rescue StandardError => e
    log_error('compose', e)
    nil
  end

  private

  def reply_prompt(text, promotions, general_url)
    list = Array(promotions).map { |promo| { titulo: promo[:title], link: promo[:link] } }
    [
      "Mensaje del cliente:\n#{text}",
      "Promociones publicadas disponibles (solo estas):\n#{JSON.pretty_generate(list)}",
      "Link general: #{general_url}"
    ].join("\n\n")
  end

  def with_chat
    key = api_key
    if key.blank?
      Rails.logger.warn 'T8t workflows promotions ai: missing OpenAI API key'
      return nil
    end

    Llm::Config.with_api_key(key, api_base: api_base) do |context|
      # OpenAI-compatible endpoint: allow new models (for example gpt-6.1-terra)
      # that are not yet in Chatwoot's model registry.
      chat = context.chat(model: model, provider: 'openai', assume_model_exists: true)
      yield chat
    end
  end

  def api_key
    account_hook_api_key.presence || system_api_key.presence || ENV['OPENAI_API_KEY'].presence
  end

  def account_hook_api_key
    hook = @conversation.account.hooks.find_by(app_id: 'openai', status: 'enabled')
    hook&.settings&.dig('api_key') || hook&.settings&.dig(:api_key)
  end

  def system_api_key
    InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_API_KEY')&.value
  end

  def api_base
    endpoint = @config.promotions['ai_endpoint'].to_s.strip.presence ||
               InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_ENDPOINT')&.value.presence ||
               ENV['OPENAI_API_BASE'].presence || 'https://api.openai.com/'
    endpoint = endpoint.chomp('/')
    endpoint.end_with?('/v1') ? endpoint : "#{endpoint}/v1"
  end

  def model
    @config.promotion_ai_model.presence ||
      InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_MODEL')&.value.presence ||
      Llm::Config::DEFAULT_MODEL
  end

  def parse_json(content)
    return content.deep_stringify_keys if content.is_a?(Hash)

    cleaned = content.to_s.strip.sub(/\A```[a-zA-Z]*\s*/, '').sub(/\s*```\z/, '').strip
    JSON.parse(cleaned)
  rescue JSON::ParserError
    nil
  end

  def log_error(stage, error)
    Rails.logger.warn "T8t workflows promotions ai #{stage}: #{error.class} #{error.message}"
  end
end
