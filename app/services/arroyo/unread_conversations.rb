# Conversaciones con mensajes entrantes posteriores al último visto.
# Se usa en el filtro y contador de la pestaña No leídos (módulo unread_tab).
class Arroyo::UnreadConversations
  def initialize(conversations, account:)
    @conversations = conversations
    @account = account
  end

  def perform
    messages = Message.arel_table
    conversations = Conversation.arel_table

    @conversations
      .joins(:messages)
      .merge(Message.incoming.reorder(nil))
      .where(messages: { account_id: @account.id })
      .where(conversations[:agent_last_seen_at].eq(nil).or(messages[:created_at].gt(conversations[:agent_last_seen_at])))
      .distinct
  end
end
