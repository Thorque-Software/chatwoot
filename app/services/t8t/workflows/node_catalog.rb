class T8t::Workflows::NodeCatalog
  TYPES = {
    'trigger.message_created' => {
      category: 'trigger',
      label: 'Mensaje entrante',
      description: 'Se dispara cuando entra o sale un mensaje en una conversación.',
      outputs: ['default'],
      fields: [
        { key: 'direction', label: 'Dirección', type: 'select', default: 'incoming',
          options: [{ value: 'incoming', label: 'Entrante' }, { value: 'outgoing', label: 'Saliente' },
                    { value: 'both', label: 'Ambas' }] },
        { key: 'only_pending', label: 'Solo conversaciones pendientes', type: 'boolean', default: false },
        { key: 'ignore_private', label: 'Ignorar notas privadas', type: 'boolean', default: true },
        { key: 'inbox_ids', label: 'IDs de bandejas (separados por coma, vacío = todas)', type: 'text', default: '' },
        { key: 'debounce_seconds', label: 'Esperar mensajes seguidos (segundos)', type: 'number', default: 0 }
      ]
    },
    'trigger.label_added' => {
      category: 'trigger',
      label: 'Etiqueta agregada',
      description: 'Se dispara cuando se agrega una etiqueta a una conversación.',
      outputs: ['default'],
      fields: [{ key: 'label', label: 'Etiqueta (vacío = cualquiera)', type: 'text', default: '' }]
    },
    'trigger.label_removed' => {
      category: 'trigger',
      label: 'Etiqueta quitada',
      description: 'Se dispara cuando se quita una etiqueta de una conversación.',
      outputs: ['default'],
      fields: [{ key: 'label', label: 'Etiqueta (vacío = cualquiera)', type: 'text', default: '' }]
    },
    'trigger.assignee_changed' => {
      category: 'trigger',
      label: 'Asignado cambiado',
      description: 'Se dispara cuando cambia el responsable de una conversación.',
      outputs: ['default'],
      fields: [{ key: 'user_id', label: 'ID de usuario (vacío = cualquiera)', type: 'number', default: '' }]
    },
    'trigger.conversation_updated' => {
      category: 'trigger',
      label: 'Conversación actualizada',
      description: 'Se dispara ante cualquier cambio en una conversación.',
      outputs: ['default'],
      fields: []
    },
    'trigger.schedule' => {
      category: 'trigger',
      label: 'Horario (cron)',
      description: 'Se ejecuta según una expresión cron en la zona horaria de la cuenta.',
      outputs: ['default'],
      fields: [{ key: 'cron', label: 'Expresión cron', type: 'text', default: '0 10 * * *' }]
    },
    'trigger.manual' => {
      category: 'trigger',
      label: 'Manual / prueba',
      description: 'Se ejecuta solo desde el botón Probar del constructor.',
      outputs: ['default'],
      fields: []
    },
    'action.condition' => {
      category: 'action',
      label: 'Condición',
      description: 'Evalúa un dato del contexto y sigue por la rama verdadera o falsa.',
      outputs: %w[true false],
      fields: [
        { key: 'field', label: 'Campo', type: 'text', default: 'conversation.status',
          placeholder: 'conversation.status, contact.custom_attributes.localidad, message.content' },
        { key: 'operator', label: 'Operador', type: 'select', default: 'eq',
          options: [{ value: 'eq', label: 'Igual' }, { value: 'not_eq', label: 'Distinto' },
                    { value: 'contains', label: 'Contiene' }, { value: 'not_contains', label: 'No contiene' },
                    { value: 'present', label: 'Tiene valor' }, { value: 'blank', label: 'Vacío' },
                    { value: 'gt', label: 'Mayor que' }, { value: 'lt', label: 'Menor que' }] },
        { key: 'value', label: 'Valor', type: 'text', default: '' }
      ]
    },
    'action.send_message' => {
      category: 'action',
      label: 'Enviar mensaje',
      description: 'Envía un mensaje de texto en la conversación actual.',
      outputs: ['default'],
      fields: [
        { key: 'text', label: 'Texto', type: 'textarea', default: 'Hola {{contact.name}}',
          placeholder: 'Podés usar {{contact.name}}, {{conversation.id}}, {{vars.variable}}' },
        { key: 'private', label: 'Nota privada', type: 'boolean', default: false }
      ]
    },
    'action.send_template' => {
      category: 'action',
      label: 'Enviar plantilla WhatsApp',
      description: 'Envía una plantilla aprobada de WhatsApp.',
      outputs: ['default'],
      fields: [
        { key: 'template_params', label: 'template_params (JSON)', type: 'json',
          default: '{"name":"","language":"es_AR","processed_params":{"body":{}}}' },
        { key: 'content', label: 'Texto de respaldo', type: 'text', default: '' }
      ]
    },
    'action.add_label' => {
      category: 'action',
      label: 'Agregar etiqueta',
      description: 'Agrega una etiqueta conservando las existentes.',
      outputs: ['default'],
      fields: [{ key: 'label', label: 'Etiqueta', type: 'text', default: '' }]
    },
    'action.remove_label' => {
      category: 'action',
      label: 'Quitar etiqueta',
      description: 'Quita una etiqueta de la conversación.',
      outputs: ['default'],
      fields: [{ key: 'label', label: 'Etiqueta', type: 'text', default: '' }]
    },
    'action.assign_user' => {
      category: 'action',
      label: 'Asignar asesor',
      description: 'Asigna la conversación a un usuario de la cuenta.',
      outputs: ['default'],
      fields: [{ key: 'user_id', label: 'ID de usuario', type: 'number', default: '' }]
    },
    'action.assign_next_user' => {
      category: 'action',
      label: 'Asignar asesor por turno',
      description: 'Abre la conversación y la asigna al siguiente asesor de la lista, guardando su presentación en vars.seller_presentation.',
      outputs: ['default'],
      fields: [{ key: 'sellers', label: 'Asesores (JSON)', type: 'json',
                 default: '[{"id":1,"presentation":"Hola, soy un asesor."}]' }]
    },
    'action.change_status' => {
      category: 'action',
      label: 'Cambiar estado',
      description: 'Cambia el estado de la conversación (abierta, pendiente, resuelta o pospuesta).',
      outputs: ['default'],
      fields: [{ key: 'status', label: 'Estado', type: 'select', default: 'open',
                 options: [{ value: 'open', label: 'Abierta' }, { value: 'pending', label: 'Pendiente' },
                           { value: 'resolved', label: 'Resuelta' }, { value: 'snoozed', label: 'Pospuesta' }] }]
    },
    'action.business_hours' => {
      category: 'action',
      label: 'Horario de atención',
      description: 'Evalúa si la hora actual está dentro del horario configurado.',
      outputs: %w[true false],
      fields: [{ key: 'schedule', label: 'Horario (JSON)', type: 'json',
                 default: '{"days":[1,2,3,4,5,6],"ranges":[{"start":"08:30","end":"12:00"},{"start":"16:30","end":"20:30"}]}' }]
    },
    'action.label_by_keywords' => {
      category: 'action',
      label: 'Etiquetar por palabras clave',
      description: 'Agrega una etiqueta según las palabras clave del texto, sin pisar otras etiquetas.',
      outputs: ['default'],
      fields: [
        { key: 'text', label: 'Texto', type: 'text', default: '{{message.content}}' },
        { key: 'rules', label: 'Reglas (JSON)', type: 'json',
          default: '[{"label":"rubro","keywords":["palabra"]}]' }
      ]
    },
    'action.send_promotions' => {
      category: 'action',
      label: 'Responder promociones',
      description: 'Detecta si el cliente pide promociones, busca publicadas en WordPress y responde con links permitidos.',
      outputs: ['default'],
      fields: [
        { key: 'enabled', label: 'Activo', type: 'boolean', default: true },
        { key: 'endpoint', label: 'Endpoint WordPress', type: 'text', default: '' },
        { key: 'general_url', label: 'Link general de promociones', type: 'text', default: '' },
        { key: 'max_results', label: 'Máximo de promociones', type: 'number', default: 3 },
        { key: 'timeout_seconds', label: 'Timeout (segundos)', type: 'number', default: 8 },
        { key: 'ai_model', label: 'Modelo IA (opcional)', type: 'text', default: '' },
        { key: 'messages', label: 'Mensajes (JSON)', type: 'json',
          default: '{"intro":"Estas son las promociones que encontré:","empty":"Podés ver todas las promociones vigentes acá:"}' }
      ]
    },
    'action.update_contact_attribute' => {
      category: 'action',
      label: 'Actualizar contacto',
      description: 'Guarda un atributo personalizado del contacto.',
      outputs: ['default'],
      fields: [
        { key: 'key', label: 'Clave', type: 'text', default: '' },
        { key: 'value', label: 'Valor', type: 'text', default: '' }
      ]
    },
    'action.update_conversation_attribute' => {
      category: 'action',
      label: 'Actualizar conversación',
      description: 'Guarda un atributo personalizado de la conversación.',
      outputs: ['default'],
      fields: [
        { key: 'key', label: 'Clave', type: 'text', default: '' },
        { key: 'value', label: 'Valor', type: 'text', default: '' }
      ]
    },
    'action.http_request' => {
      category: 'action',
      label: 'HTTP request',
      description: 'Hace una llamada HTTP y guarda la respuesta en una variable.',
      outputs: ['default'],
      fields: [
        { key: 'method', label: 'Método', type: 'select', default: 'GET',
          options: %w[GET POST PUT PATCH DELETE].map { |method| { value: method, label: method } } },
        { key: 'url', label: 'URL', type: 'text', default: 'https://' },
        { key: 'headers', label: 'Headers (JSON)', type: 'json', default: '{}' },
        { key: 'body', label: 'Body (JSON o texto)', type: 'textarea', default: '' },
        { key: 'save_as', label: 'Guardar respuesta en variable', type: 'text', default: 'response' }
      ]
    },
    'action.ai_prompt' => {
      category: 'action',
      label: 'Prompt IA',
      description: 'Consulta un modelo de IA usando la configuración OpenAI de la cuenta.',
      outputs: ['default'],
      fields: [
        { key: 'prompt', label: 'Prompt', type: 'textarea', default: '' },
        { key: 'model', label: 'Modelo (opcional)', type: 'text', default: '' },
        { key: 'save_as', label: 'Guardar respuesta en variable', type: 'text', default: 'ai_output' }
      ]
    },
    'action.delay' => {
      category: 'action',
      label: 'Esperar',
      description: 'Pausa el workflow y lo retoma después.',
      outputs: ['default'],
      fields: [
        { key: 'amount', label: 'Cantidad', type: 'number', default: 10 },
        { key: 'unit', label: 'Unidad', type: 'select', default: 'minutes',
          options: [{ value: 'seconds', label: 'Segundos' }, { value: 'minutes', label: 'Minutos' },
                    { value: 'hours', label: 'Horas' }, { value: 'days', label: 'Días' }] }
      ]
    },
    'action.end' => {
      category: 'action',
      label: 'Fin',
      description: 'Termina la ejecución del workflow.',
      outputs: [],
      fields: []
    }
  }.freeze

  class << self
    def all
      TYPES.map { |type, meta| meta.merge(type: type) }
    end

    def fetch(type)
      TYPES[type.to_s]
    end

    def valid?(type)
      TYPES.key?(type.to_s)
    end

    def trigger?(type)
      type.to_s.start_with?('trigger.')
    end
  end
end
