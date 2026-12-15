# Aplica el debounce por conversación: solo procesa el último mensaje recibido
# después de la espera configurada. Si Redis no está disponible, sigue adelante.
class T8t::Reception::Scheduler
  def initialize(conversation:, message:)
    @conversation = conversation
    @message = message
    @config = T8t::Reception::Config.new(conversation)
  end

  def perform
    store_latest
    T8t::Reception::ProcessMessageJob.set(wait: @config.debounce_seconds).perform_later(@message.id)
  end

  private

  def store_latest
    Redis::Alfred.set(T8t::Reception::Keys.latest_message(@conversation), @message.id.to_s, ex: 300)
  rescue StandardError => e
    Rails.logger.warn "T8t reception debounce: #{e.class} #{e.message}"
  end
end
