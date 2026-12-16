class T8t::Workflows::Dispatcher
  def initialize(account:, event_type:, payload:)
    @account = account
    @event_type = event_type.to_s
    @payload = (payload || {}).deep_stringify_keys
  end

  def perform
    workflows = T8t::Workflow.where(account_id: @account.id, enabled: true)
    workflows.find_each do |workflow|
      trigger = workflow.trigger_nodes.find do |node|
        T8t::Workflows::TriggerMatcher.matches?(node, @event_type, @payload)
      end
      next unless trigger

      run = workflow.runs.create!(account: @account, status: 'pending', trigger_type: @event_type, trigger_payload: @payload)
      enqueue(workflow, trigger, run)
    end
  end

  private

  def enqueue(workflow, trigger, run)
    debounce = trigger.dig('config', 'debounce_seconds').to_f
    if debounce.positive?
      store_latest_message(workflow, trigger)
      T8t::Workflows::RunJob.set(wait: debounce.seconds).perform_later(run.id)
    else
      T8t::Workflows::RunJob.perform_later(run.id)
    end
  end

  def store_latest_message(workflow, _trigger)
    message_id = @payload['message_id'] || @payload.dig('message', 'id')
    conversation_id = @payload['conversation_id'] || @payload.dig('conversation', 'id')
    return if message_id.blank? || conversation_id.blank?

    Redis::Alfred.set(
      T8t::Workflows::Keys.latest_message(workflow, conversation_id), message_id.to_s, ex: 300
    )
  rescue StandardError => e
    Rails.logger.warn "T8t workflow debounce: #{e.class} #{e.message}"
  end
end
