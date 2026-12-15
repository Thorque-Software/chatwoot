# Claves de Redis del bot de recepción. Se aíslan por cuenta para que dos
# clientes con conversaciones con el mismo ID no se pisen.
module T8t::Reception::Keys
  module_function

  def latest_message(conversation)
    "t8t:reception:latest:#{conversation.account_id}:#{conversation.id}"
  end

  def pending_locality(conversation)
    "t8t:reception:locality:#{conversation.account_id}:#{conversation.id}"
  end

  def derivation_lock(conversation)
    "t8t:reception:derived:#{conversation.account_id}:#{conversation.id}"
  end

  def round_robin(account)
    "t8t:reception:rr:#{account.id}"
  end
end
