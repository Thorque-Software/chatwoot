# Si el cliente no contesta la pregunta de localidad, deriva igual pasado el
# tiempo configurado, siempre que la conversación siga pendiente.
class T8t::Reception::LocalityTimeoutJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform(conversation_id)
    conversation = Conversation.find_by(id: conversation_id)
    return unless conversation

    config = T8t::Reception::Config.new(conversation)
    return unless config.enabled?
    return unless conversation.reload.pending?

    locality = T8t::Reception::LocalityService.new(conversation: conversation, config: config)
    return unless locality.pending?

    T8t::Reception::DerivationService.new(conversation: conversation).perform
  end
end
