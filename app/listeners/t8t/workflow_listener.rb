class T8t::WorkflowListener < BaseListener
  def message_created(event)
    message = event.data[:message]
    return unless message
    return unless T8t::Workflow.where(account_id: message.account_id, enabled: true).exists?

    conversation = message.conversation
    dispatch(message.account, 'message_created', conversation_payload(conversation).merge(
                                                  'message_id' => message.id,
                                                  'message' => {
                                                    'id' => message.id, 'content' => message.content,
                                                    'message_type' => message.message_type,
                                                    'private' => message.private, 'status' => message.status
                                                  }
                                                ))
  end

  def conversation_updated(event)
    conversation = event.data[:conversation]
    return unless conversation
    return unless T8t::Workflow.where(account_id: conversation.account_id, enabled: true).exists?

    changes = event.data[:changed_attributes] || {}
    payload = conversation_payload(conversation)
    if changes.key?('label_list')
      before, after = Array(changes['label_list'])
      (Array(after) - Array(before)).each do |label|
        dispatch(conversation.account, 'label_added', payload.merge('label' => label))
      end
      (Array(before) - Array(after)).each do |label|
        dispatch(conversation.account, 'label_removed', payload.merge('label' => label))
      end
    end
    if changes.key?('assignee_id')
      _, assignee_id = Array(changes['assignee_id'])
      dispatch(conversation.account, 'assignee_changed', payload.merge('assignee_id' => assignee_id))
    end
    dispatch(conversation.account, 'conversation_updated', payload)
  end

  private

  def conversation_payload(conversation)
    {
      'conversation_id' => conversation.id,
      'conversation' => {
        'id' => conversation.id, 'display_id' => conversation.display_id,
        'status' => conversation.status, 'assignee_id' => conversation.assignee_id,
        'inbox_id' => conversation.inbox_id, 'label_list' => conversation.label_list
      }
    }
  end

  def dispatch(account, event_type, payload)
    T8t::Workflows::Dispatcher.new(account: account, event_type: event_type, payload: payload).perform
  end
end
