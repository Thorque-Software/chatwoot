class T8t::Workflows::Templates
  DEFAULT_SCHEDULE = {
    'days' => [1, 2, 3, 4, 5, 6],
    'ranges' => [
      { 'start' => '08:30', 'end' => '12:00' },
      { 'start' => '16:30', 'end' => '20:30' }
    ]
  }.freeze

  DEFAULT_SELLERS = [
    { 'id' => 1, 'presentation' => 'Hola, soy un asesor. ¿En qué puedo ayudarte?' }
  ].freeze

  DEFAULT_RUBROS = [].freeze

  def self.all
    {
      'recepcion' => {
        key: 'recepcion',
        name: 'Bot de recepción',
        description: 'Flujo editable: saluda, etiqueta el rubro, responde promociones, pide la ' \
                     'localidad y deriva a un asesor por turno. Prendelo o apagalo desde Workflows.',
        definition: new.reception_definition
      }
    }
  end

  def self.fetch(key, account: nil)
    template = all.fetch(key.to_s) { raise KeyError, "unknown workflow template #{key}" }
    return template unless key.to_s == 'recepcion' && account

    template.merge(definition: new(account: account).reception_definition)
  end

  def initialize(account: nil)
    @account = account
  end

  # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
  def reception_definition
    nodes = [
      node('trigger-1', 'trigger.message_created', 'Mensaje entrante', 60, 80, {
             'direction' => 'incoming',
             'only_pending' => true,
             'ignore_private' => true,
             'inbox_ids' => '',
             'debounce_seconds' => 8
           }),
      node('label-1', 'action.label_by_keywords', 'Etiquetar rubro', 380, 80, {
             'text' => '{{message.content}}',
             'rules' => DEFAULT_RUBROS.to_json
           }),
      node('pending-1', 'action.condition', '¿Esperando localidad?', 700, 80, {
             'field' => 'contact.custom_attributes.t8t_waiting_locality',
             'operator' => 'eq',
             'value' => 'true'
           }),
      node('save-locality', 'action.update_contact_attribute', 'Guardar localidad', 1020, 20, {
             'key' => 'localidad',
             'value' => '{{message.content}}'
           }),
      node('clear-pending', 'action.update_contact_attribute', 'Limpiar espera', 1340, 20, {
             'key' => 't8t_waiting_locality',
             'value' => 'false'
           }),
      node('has-locality', 'action.condition', '¿Tiene localidad?', 1020, 180, {
             'field' => 'contact.custom_attributes.localidad',
             'operator' => 'present',
             'value' => ''
           }),
      node('greeting', 'action.send_message', 'Mensaje de bienvenida', 1340, 140, {
             'text' => '¡Hola! Gracias por escribirnos.',
             'private' => false
           }),
      node('promotions', 'action.send_promotions', 'Responder promociones', 1660, 180, {
             'enabled' => false,
             'endpoint' => '',
             'general_url' => '',
             'max_results' => 3,
             'timeout_seconds' => 8,
             'ai_model' => '',
             'messages' => { 'intro' => 'Estas son las promociones que encontré:',
                             'empty' => 'Podés ver todas las promociones vigentes acá:' }.to_json
           }),
      node('has-locality-after', 'action.condition', '¿Tiene localidad? (derivar)', 1980, 180, {
             'field' => 'contact.custom_attributes.localidad',
             'operator' => 'present',
             'value' => ''
           }),
      node('ask-locality', 'action.send_message', 'Preguntar localidad', 1340, 360, {
             'text' => '¿De qué localidad nos escribís?',
             'private' => false
           }),
      node('set-pending', 'action.update_contact_attribute', 'Marcar espera localidad', 1660, 400, {
             'key' => 't8t_waiting_locality',
             'value' => 'true'
           }),
      node('wait-locality', 'action.delay', 'Esperar respuesta', 1980, 400, {
             'amount' => 30,
             'unit' => 'minutes'
           }),
      node('still-pending', 'action.condition', '¿Sigue pendiente?', 2300, 400, {
             'field' => 'conversation.status',
             'operator' => 'eq',
             'value' => 'pending'
           }),
      node('assign', 'action.assign_next_user', 'Asignar asesor por turno', 1980, 120, {
             'sellers' => sellers.to_json
           }),
      node('business-hours', 'action.business_hours', '¿Está en horario?', 2300, 120, {
             'schedule' => DEFAULT_SCHEDULE.to_json
           }),
      node('has-presentation', 'action.condition', '¿Tiene presentación?', 2620, 20, {
             'field' => 'vars.seller_presentation',
             'operator' => 'present',
             'value' => ''
           }),
      node('presentation', 'action.send_message', 'Presentación del asesor', 2940, 20, {
             'text' => '{{vars.seller_presentation}}',
             'private' => false
           }),
      node('outside-handoff', 'action.send_message', 'Mensaje fuera de horario', 2620, 220, {
             'text' => 'Te derivamos al sector especializado.',
             'private' => false
           }),
      node('outside-wait', 'action.send_message', 'Mensaje de espera', 2940, 220, {
             'text' => 'Un asesor va a retomar tu consulta cuando esté en el local.',
             'private' => false
           }),
      node('end', 'action.end', 'Fin', 3300, 120, {})
    ]

    edges = [
      edge('trigger-1', 'default', 'label-1'),
      edge('label-1', 'default', 'pending-1'),
      edge('pending-1', 'true', 'save-locality'),
      edge('pending-1', 'false', 'has-locality'),
      edge('save-locality', 'default', 'clear-pending'),
      edge('clear-pending', 'default', 'assign'),
      edge('has-locality', 'true', 'greeting'),
      edge('has-locality', 'false', 'greeting'),
      edge('greeting', 'default', 'promotions'),
      edge('promotions', 'default', 'has-locality-after'),
      edge('has-locality-after', 'true', 'assign'),
      edge('has-locality-after', 'false', 'ask-locality'),
      edge('ask-locality', 'default', 'set-pending'),
      edge('set-pending', 'default', 'wait-locality'),
      edge('wait-locality', 'default', 'still-pending'),
      edge('still-pending', 'true', 'assign'),
      edge('still-pending', 'false', 'end'),
      edge('assign', 'default', 'business-hours'),
      edge('business-hours', 'true', 'has-presentation'),
      edge('business-hours', 'false', 'outside-handoff'),
      edge('has-presentation', 'true', 'presentation'),
      edge('has-presentation', 'false', 'end'),
      edge('presentation', 'default', 'end'),
      edge('outside-handoff', 'default', 'outside-wait'),
      edge('outside-wait', 'default', 'end')
    ]
    { 'nodes' => nodes, 'edges' => edges }
  end
  # rubocop:enable Metrics/MethodLength, Metrics/AbcSize

  private

  def sellers
    return DEFAULT_SELLERS unless @account

    users = @account.users.order(:id).limit(3).to_a
    return DEFAULT_SELLERS if users.empty?

    users.map do |user|
      first_name = user.name.to_s.split.first.presence || 'un asesor'
      { 'id' => user.id, 'presentation' => "Hola, soy #{first_name}. ¿En qué te ayudo?" }
    end
  end

  # rubocop:disable Metrics/ParameterLists
  def node(id, type, name, pos_x, pos_y, config)
    { 'id' => id, 'type' => type, 'name' => name, 'config' => config,
      'position' => { 'x' => pos_x, 'y' => pos_y } }
  end
  # rubocop:enable Metrics/ParameterLists

  def edge(source, handle, target)
    { 'id' => "e-#{source}-#{handle}-#{target}", 'source' => source, 'sourceHandle' => handle,
      'target' => target, 'targetHandle' => 'input' }
  end
end
