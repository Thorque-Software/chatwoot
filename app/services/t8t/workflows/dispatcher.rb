class T8t::Workflows::Dispatcher
  def initialize(account:, event_type:, payload:)
    @account = account
    @event_type = event_type.to_s
    @payload = (payload || {}).deep_stringify_keys
  end

  def perform
    workflows = T8t::Workflow.where(account_id: @account.id, enabled: true)
    workflows.find_each do |workflow|
      next unless workflow.trigger_nodes.any? { |node| T8t::Workflows::TriggerMatcher.matches?(node, @event_type, @payload) }

      run = workflow.runs.create!(account: @account, status: 'pending', trigger_type: @event_type, trigger_payload: @payload)
      T8t::Workflows::RunJob.perform_later(run.id)
    end
  end
end
