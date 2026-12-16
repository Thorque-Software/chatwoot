class T8t::Workflows::Runner
  MAX_STEPS = 100

  attr_reader :run, :workflow, :account

  def initialize(run)
    @run = run
    @workflow = run.workflow
    @account = run.account
  end

  def perform
    run.update!(status: 'running', started_at: run.started_at || Time.current)
    @context = build_context(run.trigger_payload || {})
    run.update!(context: @context)
    node_id = start_node_id
    if node_id == :skip
      run.finish!('cancelled')
      return
    end
    execute_from(node_id)
  rescue StandardError => e
    Rails.logger.error("T8t workflow run #{run.id} failed: #{e.class} #{e.message}")
    fail_run(e)
  end

  private

  def start_node_id
    if run.resume_node_id.present?
      node_id = run.resume_node_id
      run.update!(resume_node_id: nil, resume_at: nil)
      return node_id
    end

    payload = (run.trigger_payload || {}).deep_stringify_keys
    trigger = matching_trigger(payload)
    raise 'El workflow no tiene un disparador compatible' unless trigger

    run.update!(trigger_type: run.trigger_type.presence || event_type_for(trigger, payload))
    @context['trigger'] = { 'type' => trigger['type'], 'node_id' => trigger['id'], 'config' => trigger['config'] }
    run.update!(context: @context)
    return :skip if outdated_latest_message?(trigger)

    next_node_id(trigger['id'], 'default')
  end

  def outdated_latest_message?(trigger)
    return false unless trigger['type'].to_s == 'trigger.message_created'
    return false unless trigger.dig('config', 'debounce_seconds').to_f.positive?

    payload = (run.trigger_payload || {}).deep_stringify_keys
    message_id = payload['message_id'] || payload.dig('message', 'id')
    conversation_id = payload['conversation_id'] || payload.dig('conversation', 'id')
    return false if message_id.blank? || conversation_id.blank?

    latest = Redis::Alfred.get(T8t::Workflows::Keys.latest_message(workflow, conversation_id))
    latest.present? && latest.to_s != message_id.to_s
  rescue StandardError
    false
  end

  def matching_trigger(payload)
    return workflow.trigger_nodes.find { |node| node['type'] == 'trigger.manual' } || workflow.trigger_nodes.first if payload['__manual']

    event_type = run.trigger_type.presence || 'manual'
    workflow.trigger_nodes.find { |node| T8t::Workflows::TriggerMatcher.matches?(node, event_type, payload) }
  end

  def event_type_for(_trigger, _payload)
    run.trigger_type.presence || 'manual'
  end

  def execute_from(node_id)
    steps = 0
    while node_id.present?
      steps += 1
      raise 'Se superó el máximo de pasos del workflow' if steps > MAX_STEPS

      node = workflow.node(node_id)
      raise "No se encontró el nodo #{node_id}" unless node

      result = execute_logged(node)
      run.update!(context: @context)
      return finish_success if result[:stop]
      return schedule_resume(node, result[:outcome], result[:until]) if result[:wait]

      node_id = next_node_id(node['id'], result[:outcome] || 'default')
    end
    finish_success
  end

  def execute_logged(node)
    step = run.steps.create!(node_id: node['id'], node_type: node['type'], status: 'running',
                             input: node['config'] || {}, started_at: Time.current)
    output, outcome, extra = execute_node(node)
    step.update!(status: 'completed', output: output || {}, finished_at: Time.current)
    (extra || {}).merge(outcome: outcome || 'default')
  rescue StandardError => e
    step.update!(status: 'failed', error: "#{e.class}: #{e.message}", finished_at: Time.current) if step
    raise
  end

  def execute_node(node)
    type = node['type'].to_s
    case type
    when 'action.condition' then execute_condition(node)
    when 'action.send_message' then [send_message(node), 'default']
    when 'action.send_template' then [send_template(node), 'default']
    when 'action.add_label' then [add_label(node), 'default']
    when 'action.remove_label' then [remove_label(node), 'default']
    when 'action.assign_user' then [assign_user(node), 'default']
    when 'action.assign_next_user' then [assign_next_user(node), 'default']
    when 'action.change_status' then [change_status(node), 'default']
    when 'action.business_hours' then execute_business_hours(node)
    when 'action.label_by_keywords' then [label_by_keywords(node), 'default']
    when 'action.send_promotions' then [send_promotions(node), 'default']
    when 'action.update_contact_attribute' then [update_contact_attribute(node), 'default']
    when 'action.update_conversation_attribute' then [update_conversation_attribute(node), 'default']
    when 'action.http_request' then [http_request(node), 'default']
    when 'action.ai_prompt' then [ai_prompt(node), 'default']
    when 'action.delay' then delay(node)
    when 'action.end' then [{}, 'default', { stop: true }]
    else raise "Tipo de nodo no soportado: #{type}"
    end
  end

  def execute_condition(node)
    config = node['config'] || {}
    field = config['field'].to_s
    expected = interpolator.render(config['value'])
    actual = interpolator.lookup(field)
    result = compare(actual, config['operator'].presence || 'eq', expected)
    [{ 'field' => field, 'actual' => actual, 'expected' => expected, 'result' => result },
     result ? 'true' : 'false']
  end

  def compare(actual, operator, expected)
    case operator.to_s
    when 'eq' then equal_values?(actual, expected)
    when 'not_eq' then !equal_values?(actual, expected)
    when 'contains' then actual.to_s.include?(expected.to_s)
    when 'not_contains' then !actual.to_s.include?(expected.to_s)
    when 'present' then actual.present?
    when 'blank' then actual.blank?
    when 'gt' then actual.to_f > expected.to_f
    when 'lt' then actual.to_f < expected.to_f
    else false
    end
  end

  def equal_values?(actual, expected)
    return ActiveModel::Type::Boolean.new.cast(expected) == actual if actual == true || actual == false
    return actual.to_f == expected.to_f if actual.is_a?(Numeric) && expected.to_s.match?(/\A-?\d+(\.\d+)?\z/)

    actual.to_s == expected.to_s
  end

  def send_message(node)
    conversation = current_conversation!
    text = interpolator.render((node['config'] || {})['text']).to_s
    raise 'El mensaje está vacío' if text.blank?

    private_message = ActiveModel::Type::Boolean.new.cast((node['config'] || {})['private']) == true
    message = Messages::MessageBuilder.new(nil, conversation, content: text, message_type: 'outgoing',
                                                              private: private_message,
                                                              content_attributes: workflow_attributes(node)).perform
    { 'message_id' => message.id }
  end

  def send_template(node)
    conversation = current_conversation!
    config = node['config'] || {}
    template_params = parse_json_object(config['template_params']) || {}
    template_params = interpolator.render(template_params)
    params = template_params.deep_stringify_keys.merge('template_params' => template_params)
    content = interpolator.render(config['content']).to_s.presence || "Plantilla #{template_params['name']}"
    message = Messages::MessageBuilder.new(nil, conversation, content: content, message_type: 'outgoing', private: false,
                                                              template_params: template_params,
                                                              content_attributes: workflow_attributes(node)).perform
    params.merge('message_id' => message.id)
  end

  def add_label(node)
    conversation = current_conversation!
    label = interpolator.render((node['config'] || {})['label']).to_s.strip
    raise 'La etiqueta está vacía' if label.blank?

    conversation.add_labels([label])
    refresh_conversation!(conversation)
    { 'labels' => conversation.label_list }
  end

  def remove_label(node)
    conversation = current_conversation!
    label = interpolator.render((node['config'] || {})['label']).to_s.strip
    conversation.update_labels(conversation.label_list - [label])
    refresh_conversation!(conversation)
    { 'labels' => conversation.label_list }
  end

  def assign_user(node)
    conversation = current_conversation!
    user_id = interpolator.render((node['config'] || {})['user_id']).to_i
    assigned = Conversations::AssignmentService.new(conversation: conversation, assignee_id: user_id).perform
    refresh_conversation!(conversation)
    { 'assignee_id' => conversation.assignee_id, 'assigned' => assigned&.id }
  end

  def assign_next_user(node)
    conversation = current_conversation!
    sellers = available_sellers(node)
    seller = next_seller(node, sellers)
    conversation.bot_handoff!
    Conversations::AssignmentService.new(conversation: conversation, assignee_id: seller['id'].to_i).perform
    refresh_conversation!(conversation)
    presentation = seller['presentation'].to_s
    save_variable('seller_id', seller['id'].to_i)
    save_variable('seller_presentation', presentation)
    { 'assignee_id' => conversation.assignee_id, 'presentation' => presentation }
  end

  def available_sellers(node)
    sellers = parse_json_array((node['config'] || {})['sellers']).select { |seller| seller['id'].present? }
    sellers = sellers.select { |seller| account.users.exists?(id: seller['id'].to_i) }
    raise 'No hay asesores configurados para asignar' if sellers.empty?

    sellers
  end

  def next_seller(node, sellers)
    index = (Redis::Alfred.incr(T8t::Workflows::Keys.round_robin(workflow, node['id'])) - 1) % sellers.size
    sellers[index]
  rescue StandardError
    sellers.first
  end

  def change_status(node)
    conversation = current_conversation!
    status = (node['config'] || {})['status'].to_s
    raise 'Estado inválido' unless %w[open pending resolved snoozed].include?(status)

    conversation.update!(status: status)
    refresh_conversation!(conversation)
    { 'status' => conversation.status }
  end

  def execute_business_hours(node)
    schedule = parse_json_object((node['config'] || {})['schedule']) || {}
    timezone = ActiveSupport::TimeZone[T8t::Setting.for(account).timezone] || ActiveSupport::TimeZone['UTC']
    result = T8t::Workflows::BusinessHours.new(schedule, timezone: timezone).open?
    [{ 'open' => result }, result ? 'true' : 'false']
  end

  def label_by_keywords(node)
    conversation = current_conversation!
    config = node['config'] || {}
    text = interpolator.render(config['text']).to_s
    rules = parse_json_array(config['rules'])
    label = T8t::Workflows::KeywordLabelService.new(conversation: conversation, text: text, rules: rules).perform
    refresh_conversation!(conversation) if label.present?
    { 'label' => label, 'labels' => conversation.label_list }
  end

  def send_promotions(node)
    conversation = current_conversation!
    message_id = @context.dig('message', 'id') || @context['message_id']
    message = account.messages.find_by(id: message_id)
    return { 'reply' => nil } unless message

    raw = (node['config'] || {}).deep_dup
    raw['messages'] = parse_json_object(raw['messages']) if raw['messages'].is_a?(String)
    settings = T8t::Workflows::Promotions::Config.new(raw)
    reply = T8t::Workflows::Promotions::Service.new(conversation: conversation, message: message, config: settings).reply
    return { 'reply' => nil } if reply.blank?

    sent = Messages::MessageBuilder.new(nil, conversation, content: reply, message_type: 'outgoing', private: false,
                                                           content_attributes: workflow_attributes(node)).perform
    { 'message_id' => sent.id, 'reply' => reply }
  end

  def update_contact_attribute(node)
    conversation = current_conversation!
    config = node['config'] || {}
    key = interpolator.render(config['key']).to_s.strip
    raise 'La clave está vacía' if key.blank?

    contact = conversation.contact
    contact.custom_attributes = (contact.custom_attributes || {}).merge(key => interpolator.render(config['value']))
    contact.save!
    @context['contact'] = serialize_contact(contact)
    { 'key' => key, 'value' => contact.custom_attributes[key] }
  end

  def update_conversation_attribute(node)
    conversation = current_conversation!
    config = node['config'] || {}
    key = interpolator.render(config['key']).to_s.strip
    raise 'La clave está vacía' if key.blank?

    conversation.custom_attributes = (conversation.custom_attributes || {}).merge(key => interpolator.render(config['value']))
    conversation.save!
    refresh_conversation!(conversation)
    { 'key' => key, 'value' => conversation.custom_attributes[key] }
  end

  def http_request(node)
    config = node['config'] || {}
    method = (config['method'].presence || 'GET').to_s.upcase
    url = interpolator.render(config['url']).to_s
    raise 'La URL está vacía' if url.blank?

    uri = URI.parse(url)
    request = Net::HTTP.const_get(method.capitalize).new(uri)
    headers = interpolator.render(parse_json_object(config['headers']) || {})
    headers.each { |key, value| request[key.to_s] = value.to_s }
    body = build_http_body(config['body'], request)
    request.body = body if body.present?
    response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == 'https',
                                                       open_timeout: 10, read_timeout: 20) do |http|
      http.request(request)
    end
    parsed = parse_json_value(response.body)
    save_variable(config['save_as'].presence || 'response', { 'status' => response.code.to_i, 'body' => parsed })
    { 'status' => response.code.to_i, 'body' => parsed }
  rescue URI::InvalidURIError, SocketError, SystemCallError, Timeout::Error => e
    raise "Error HTTP: #{e.message}"
  end

  def build_http_body(raw_body, request)
    return nil if raw_body.blank?

    rendered = interpolator.render(raw_body)
    if rendered.is_a?(Hash) || rendered.is_a?(Array)
      request['Content-Type'] ||= 'application/json'
      rendered.to_json
    else
      rendered.to_s
    end
  end

  def ai_prompt(node)
    config = node['config'] || {}
    prompt = interpolator.render(config['prompt']).to_s
    raise 'El prompt está vacío' if prompt.blank?

    content = T8t::Workflows::AiPromptService.new(account: account, model: config['model']).perform(prompt)
    save_variable(config['save_as'].presence || 'ai_output', content)
    { 'content' => content }
  end

  def delay(node)
    config = node['config'] || {}
    amount = config['amount'].to_f
    unit = config['unit'].presence || 'minutes'
    raise 'Unidad de espera inválida' unless %w[seconds minutes hours days].include?(unit)

    until_time = Time.current + amount.public_send(unit)
    [{ 'until' => until_time.iso8601 }, 'default', { wait: true, until: until_time }]
  end

  def schedule_resume(node, outcome, until_time)
    next_id = next_node_id(node['id'], outcome || 'default')
    return finish_success if next_id.blank?

    until_time ||= Time.current
    run.update!(status: 'waiting', resume_node_id: next_id, resume_at: until_time)
    T8t::Workflows::ResumeJob.set(wait_until: until_time).perform_later(run.id)
  end

  def next_node_id(node_id, outcome = 'default')
    edge = workflow.outgoing_edges(node_id, outcome)
    edge && edge['target'].to_s
  end

  def current_conversation!
    conversation_id = @context.dig('conversation', 'id') || @context['conversation_id']
    conversation = account.conversations.find_by(id: conversation_id)
    raise 'El workflow no tiene una conversación en el contexto' unless conversation

    conversation
  end

  def refresh_conversation!(conversation)
    conversation.reload
    @context['conversation'] = serialize_conversation(conversation)
  end

  def workflow_attributes(node)
    { t8t_kind: 'workflow', t8t_workflow_id: workflow.id, t8t_workflow_node_id: node['id'],
      arroyo_kind: 'workflow', arroyo_workflow_id: workflow.id, arroyo_workflow_node_id: node['id'] }
  end

  def interpolator
    @interpolator ||= T8t::Workflows::Interpolator.new(@context)
  end

  def save_variable(key, value)
    @context['vars'] ||= {}
    @context['vars'][key.to_s] = value
    @interpolator = T8t::Workflows::Interpolator.new(@context)
  end

  def build_context(payload)
    context = (run.context || {}).deep_dup
    context = {} if context.blank?
    context['vars'] ||= {}
    context['account_id'] = account.id
    context['trigger_payload'] = payload
    conversation_id = payload['conversation_id'] || payload.dig('conversation', 'id') ||
                      context.dig('conversation', 'id')
    context['conversation_id'] = conversation_id if conversation_id.present?
    conversation = account.conversations.find_by(id: conversation_id) if conversation_id.present?
    context['conversation'] = serialize_conversation(conversation) if conversation
    context['contact'] = serialize_contact(conversation.contact) if conversation&.contact
    message_id = payload['message_id'] || payload.dig('message', 'id') || context.dig('message', 'id')
    message = account.messages.find_by(id: message_id) if message_id.present?
    context['message'] = serialize_message(message) if message
    context
  end

  def serialize_conversation(conversation)
    {
      'id' => conversation.id, 'display_id' => conversation.display_id, 'status' => conversation.status,
      'label_list' => conversation.label_list, 'assignee_id' => conversation.assignee_id,
      'inbox_id' => conversation.inbox_id,
      'custom_attributes' => conversation.custom_attributes || {}
    }
  end

  def serialize_contact(contact)
    {
      'id' => contact.id, 'name' => contact.name, 'phone_number' => contact.phone_number,
      'email' => contact.email, 'custom_attributes' => contact.custom_attributes || {}
    }
  end

  def serialize_message(message)
    {
      'id' => message.id, 'content' => message.content, 'message_type' => message.message_type,
      'private' => message.private, 'status' => message.status,
      'content_attributes' => message.content_attributes || {}
    }
  end

  def parse_json_object(value)
    return value.deep_stringify_keys if value.is_a?(Hash)
    return nil if value.blank?

    parsed = JSON.parse(value.to_s)
    parsed.is_a?(Hash) ? parsed.deep_stringify_keys : nil
  rescue JSON::ParserError
    nil
  end

  def parse_json_array(value)
    parsed = value.is_a?(Array) ? value : JSON.parse(value.to_s)
    if parsed.is_a?(Array)
      parsed.map { |item| item.respond_to?(:deep_stringify_keys) ? item.deep_stringify_keys : item }
    else
      []
    end
  rescue JSON::ParserError, TypeError
    []
  end

  def parse_json_value(value)
    JSON.parse(value.to_s)
  rescue JSON::ParserError, TypeError
    value
  end

  def finish_success
    run.finish!('completed')
  end

  def fail_run(error)
    run.finish!('failed', "#{error.class}: #{error.message}")
  end
end
