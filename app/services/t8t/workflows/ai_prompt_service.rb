require 'ruby_llm'

class T8t::Workflows::AiPromptService
  def initialize(account:, model: nil)
    @account = account
    @model = model.presence
  end

  def perform(prompt)
    key = api_key
    raise 'Falta configurar una clave OpenAI en la cuenta o en Captain' if key.blank?

    Llm::Config.with_api_key(key, api_base: api_base) do |context|
      chat = context.chat(model: model, provider: 'openai', assume_model_exists: true)
      chat.ask(prompt).content.to_s.strip
    end
  end

  private

  def api_key
    hook = @account.hooks.find_by(app_id: 'openai', status: 'enabled')
    hook_key = hook&.settings&.dig('api_key') || hook&.settings&.dig(:api_key)
    hook_key.presence || InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_API_KEY')&.value.presence || ENV['OPENAI_API_KEY'].presence
  end

  def api_base
    endpoint = InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_ENDPOINT')&.value.presence ||
               ENV['OPENAI_API_BASE'].presence || 'https://api.openai.com/'
    endpoint = endpoint.chomp('/')
    endpoint.end_with?('/v1') ? endpoint : "#{endpoint}/v1"
  end

  def model
    @model.presence || InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_MODEL')&.value.presence ||
      Llm::Config::DEFAULT_MODEL
  end
end
