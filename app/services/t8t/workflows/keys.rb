module T8t::Workflows::Keys
  module_function

  def latest_message(workflow, conversation_id)
    "t8t:workflows:latest:#{workflow.account_id}:#{workflow.id}:#{conversation_id}"
  end

  def round_robin(workflow, node_id)
    "t8t:workflows:rr:#{workflow.account_id}:#{workflow.id}:#{node_id}"
  end
end
