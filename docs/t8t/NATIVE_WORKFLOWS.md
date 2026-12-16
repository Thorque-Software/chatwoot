# Flujos nativos de T8t

Builder libre de flujos por cuenta dentro de **Super Admin → Cuenta → Workflows**,
con una vista global en **Super Admin → Flujos T8t**.

## Modelo

- `t8t_workflows`: por cuenta, nombre, `enabled`, versión y definición JSONB (`nodes` + `edges`).
- `t8t_workflow_runs`: cada ejecución (pendiente, corriendo, esperando, completada, fallida, cancelada).
- `t8t_workflow_run_steps`: log de cada nodo ejecutado, con entrada/salida/error.

La definición usa `nodes` con `id`, `type`, `name`, `config`, `position` y `edges` con `source`, `sourceHandle`, `target`, `targetHandle`.

## Motor

- `T8t::WorkflowListener` recibe eventos de mensajes, etiquetas, asignaciones y cambios de conversación y los entrega a `T8t::Workflows::Dispatcher`.
- `T8t::Workflows::RunJob` ejecuta `T8t::Workflows::Runner`.
- `T8t::Workflows::ResumeJob` retoma flujos pausados por `action.delay`.
- `T8t::Workflows::SchedulerJob` corre cada minuto para `trigger.schedule` con expresiones cron en la zona horaria de la cuenta.
- `T8t::Workflows::NodeCatalog` define los tipos de nodo disponibles para el backend y el builder Vue.
- `T8t::Workflows::Templates` contiene las plantillas instalables.

## Plantillas

- **Bot de recepción** (`recepcion`): flujo editable con mensaje entrante, etiquetado por palabras clave, bienvenida, promociones de WordPress, pregunta de localidad con espera, horario de atención, asignación por turno y mensajes de ausencia. Se instala desde Workflows → **Instalar un flujo** y se prende o apaga con el botón Activar / Pausar.

## Nodos

- Disparadores: `trigger.message_created` (dirección, solo pendientes, ignorar notas privadas, bandejas y debounce), `trigger.label_added`, `trigger.label_removed`, `trigger.assignee_changed`, `trigger.conversation_updated`, `trigger.schedule`, `trigger.manual`.
- Acciones: condición, enviar mensaje, enviar plantilla WhatsApp, agregar/quitar etiqueta, etiquetar por palabras clave, asignar asesor, asignar asesor por turno, cambiar estado, horario de atención, actualizar atributos de contacto/conversación, responder promociones, HTTP request, prompt IA, esperar y fin.

Las variables se interpolan con `{{conversation.id}}`, `{{contact.custom_attributes.localidad}}`, `{{message.content}}` o `{{vars.nombre}}` donde `nombre` sea el `save_as` de un HTTP request, un prompt IA o el asesor asignado.
