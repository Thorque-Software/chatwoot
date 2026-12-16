class T8t::Workflows::TriggerMatcher
  def self.matches?(node, event_type, payload)
    new(node, event_type, payload).matches?
  end

  def initialize(node, event_type, payload)
    @node = node
    @event_type = event_type.to_s
    @config = (node['config'] || {}).deep_stringify_keys
    @payload = (payload || {}).deep_stringify_keys
  end

  # rubocop:disable Metrics/CyclomaticComplexity
  def matches?
    case @node['type'].to_s
    when 'trigger.message_created' then message_created?
    when 'trigger.label_added' then label_event?('label_added')
    when 'trigger.label_removed' then label_event?('label_removed')
    when 'trigger.assignee_changed' then assignee_changed?
    when 'trigger.conversation_updated' then @event_type == 'conversation_updated'
    when 'trigger.schedule' then @event_type == 'schedule'
    when 'trigger.manual' then @event_type == 'manual'
    else false
    end
  end
  # rubocop:enable Metrics/CyclomaticComplexity

  private

  # rubocop:disable Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
  def message_created?
    return false unless @event_type == 'message_created'

    message = @payload['message'] || {}
    conversation = @payload['conversation'] || {}
    direction = @config['direction'].presence || 'incoming'
    return false if direction != 'both' && message['message_type'].to_s != direction
    return false if truthy?(@config['only_pending']) && conversation['status'].to_s != 'pending'
    return false if truthy?(@config.fetch('ignore_private', true)) && message['private'] == true
    return false unless inbox_selected?(conversation)

    true
  end
  # rubocop:enable Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity

  def inbox_selected?(conversation)
    ids = @config['inbox_ids'].to_s.split(',').filter_map { |id| id.strip.to_i if id.strip.match?(/\A\d+\z/) }
    ids.empty? || ids.include?(conversation['inbox_id'].to_i)
  end

  def label_event?(event_type)
    return false unless @event_type == event_type

    expected = @config['label'].to_s.strip
    expected.present? ? @payload['label'].to_s == expected : true
  end

  def assignee_changed?
    return false unless @event_type == 'assignee_changed'

    expected = @config['user_id'].to_s.strip
    expected.present? ? @payload['assignee_id'].to_s == expected : true
  end

  def truthy?(value)
    ActiveModel::Type::Boolean.new.cast(value) == true
  end
end
