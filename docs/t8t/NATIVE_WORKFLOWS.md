# Workflows nativos de T8t

Builder libre de workflows por cuenta, dentro de **Super Admin → Cuenta → Workflows**.

## Modelo

- `t8t_workflows`: por cuenta, nombre, `enabled`, versión y definición JSONB (`nodes` + `edges`).
- `t8t_workflow_runs`: cada ejecución (pendiente, corriendo, esperando, completada, fallida).
- `t8t_workflow_run_steps`: log de cada nodo ejecutado, con entrada/salida/error.

La definición usa `nodes` con `id`, `type`, `name`, `config`, `position` y `edges` con `source`, `sourceHandle`, `target`, `targetHandle`.

## Motor

- `T8t::WorkflowListener` recibe eventos de mensajes, etiquetas, asignaciones y cambios de conversación y los entrega a `T8t::Workflows::Dispatcher`.
- `T8t::Workflows::RunJob` ejecuta `T8t::Workflows::Runner`.
- `T8t::Workflows::ResumeJob` retoma workflows pausados por `action.delay`.
- `T8t::Workflows::SchedulerJob` corre cada minuto para `trigger.schedule` con expresiones cron en la zona horaria de la cuenta.
- `T8t::Workflows::NodeCatalog` define los tipos de nodo disponibles para el backend y el builder Vue.

## Nodos iniciales

- Disparadores: `trigger.message_created`, `trigger.label_added`, `trigger.label_removed`, `trigger.assignee_changed`, `trigger.conversation_updated`, `trigger.schedule`, `trigger.manual`.
- Acciones: condición, enviar mensaje, enviar plantilla WhatsApp, agregar/quitar etiqueta, asignar asesor, actualizar atributos de contacto/conversación, HTTP request, prompt IA, esperar y fin.

Las variables se interpolan con `{{conversation.id}}`, `{{contact.custom_attributes.localidad}}`, `{{message.content}}` o `{{vars.nombre}}` donde `nombre` sea el `save_as` de un HTTP request o prompt IA.
