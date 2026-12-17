# Implementación de módulos — Fase 3

## Estrategia

Se hace en tres cortes para no mezclar la estructura con el cambio de comportamiento:

1. **Base de configuración (este corte):** tabla nueva, modelo, registro de módulos, servicio de migración y backfill. La app sigue usando `Arroyo::Setting`; no cambia el comportamiento.
2. **Cambio de fuente y panel:** `Arroyo::Setting` pasa a leer la configuración nueva, se agrega la pantalla de módulos en Super Admin y se quita la configuración de Arroyo de los ajustes del cliente.
3. **Valores de Arroyo a configuración:** etiquetas, plantillas, rubros y vendedores dejan de estar hardcodeados.

## Corte 1 — Base de configuración

Archivos:

- `db/migrate/20261202144958_create_thorque_account_configs.rb`
- `db/migrate/20261202145000_backfill_thorque_account_configs.rb`
- `app/models/thorque.rb`
- `app/models/thorque/account_config.rb`
- `app/models/thorque/modules.rb`
- `app/services/thorque/config_migration.rb`
- `app/models/account.rb` (`has_one :thorque_account_config`)
- `config/locales/thorque.es.yml`
- `config/locales/thorque.en.yml`
- Specs de modelo y de migración.

### Tabla

`thorque_account_configs`:

- `account_id` único;
- `config` JSONB con `version`, `labels` y `modules`;
- `meta_ads_token` cifrado;
- timestamps.

La tabla vieja `arroyo_settings` queda intacta como respaldo.

### Forma del config

```json
{
  "version": 1,
  "timezone": "America/Argentina/Buenos_Aires",
  "labels": {
    "won": "vendido",
    "lost": "noquierenada",
    "lost_legacy": ["venta-perdida"],
    "follow_up": "seguimiento",
    "do_not_contact": "no-contactar",
    "cancelled": "venta-cancelada",
    "manual_follow_up": "seguimiento-manual",
    "repurchase": "recompra"
  },
  "modules": {
    "sales_panel": {},
    "follow_ups": {},
    "post_sale": {},
    "window_nudge": {},
    "ads_attribution": {},
    "email_marketing": {}
  }
}
```

### Migración de datos

`Thorque::ConfigMigration` transforma una fila de `arroyo_settings`:

- `agent_panel` + `funnel_board` → `modules.sales_panel`;
- `post_sale` → `modules.post_sale` (sin `trigger_label`);
- `funnel_board.window_nudge` → `modules.window_nudge`;
- `follow_up` → `modules.follow_ups`;
- `ads_attribution` y `email_marketing` → sus módulos;
- etiquetas de Arroyo → `labels` (`won`, `lost`, `lost_legacy`, `repurchase`);
- rubros `bici`/`aparatosgim` → `modules.post_sale.rubros`.

El backfill copia `meta_ads_token` desencriptando con el modelo viejo y encriptando con el nuevo, usando las mismas claves.

### Criterios de aceptación del corte 1

- La tabla nueva existe y el backfill deja una fila por cuenta.
- La configuración migrada conserva todos los valores activos de Arroyo.
- `Arroyo::Setting` sigue funcionando igual; no hay cambios de comportamiento.
- Los specs nuevos pasan.
- El schema queda actualizado.

## Corte 2 — Cambio de fuente y panel

Implementado:

- `Arroyo::Setting` es un alias de `Thorque::AccountConfig`; la vista vieja (`section`, `feature_enabled?`, `label_outcome`, `lost_labels`) vive en `Thorque::LegacyAccountConfigView`.
- `Thorque::LegacyConfigWriter` traduce los cambios con forma vieja para los specs y el código de transición.
- Los jobs usan scopes sobre la configuración nueva (`with_follow_ups_enabled`, `with_window_nudge_enabled`).
- Se agrega `SuperAdmin::AccountModulesController` y la pantalla “Módulos” en el detalle de cuenta.
- La pantalla tiene un switch por módulo y un editor JSON para la configuración avanzada; la cuenta tiene timezone, etiquetas y token de Meta.
- El panel incluye una guía en español que explica cada opción, cómo editarla y las equivalencias con la configuración vieja.
- El token de Meta se administra en Cuenta; no se muestra, se puede reemplazar o borrar.
- Se elimina la ruta, el controlador, la política, la vista y el menú de `Ajustes → Arroyo`.
- Se eliminan los componentes Vue de configuración de Arroyo.
- La pestaña Seguimientos usa paginación server-side (25 por página, máximo 100), filtro por estado, `meta` y footer; los totales/agenda son globales y el detalle se calcula solo para la página. Se preloadan configuración, etiquetas y contactos para evitar N+1.
- Specs: 194 ejemplos, 0 fallas (incluye toda la suite de Arroyo y la nueva pantalla de Super Admin). Seguimientos: 10 ejemplos backend y 13 frontend.

Pendiente para una próxima iteración:

- Reemplazar el editor JSON por formularios generados desde el registro de módulos.
- Portar las validaciones del modelo viejo al modelo nuevo.
- Migrar los valores hardcodeados de etiquetas, plantillas y rubros (Corte 3).

## Corte 3 — Valores de Arroyo a configuración

Implementado:

- Etiquetas por rol en todos los servicios (`do_not_contact`, `cancelled`, `follow_up`, `manual_follow_up`, `inactive`, `won`, `lost` y `lost_legacy`).
- Rubros por cliente para seguimientos y postventa.
- Plantillas de postventa leídas desde la configuración del cliente, no desde `postventa_<etapa>`.
- Aliases de vendedores: los clientes nuevos arrancan sin aliases; el backfill conserva los de Arroyo.

Pendiente de limpieza (Fase 3.5):

- Eliminar la sección muerta `window_keeper`.
- Eliminar las tablas `arroyo_social_*` sin uso.

## Estado

- Corte 1: implementado en la rama `feat/thorque-modules`. Specs y backfill probados contra Postgres de prueba.
- Corte 2: implementado en la misma rama. La suite de Arroyo y la pantalla de Super Admin pasan.
- Corte 3: implementado: etiquetas y rubros salen de la configuración, y las plantillas de postventa usan el nombre configurado. 212 ejemplos, 0 fallas.
- Panel de módulos: guía en español y token de Meta en Cuenta. Spec del panel: 9 ejemplos, 0 fallas.
- Validación con datos reales: se restauró el dump de producción en una base de prueba, se corrieron las migraciones y el backfill dejó la cuenta 1 con `lost=noquierenada`, `vendido`, aliases de Arroyo, rubros `bici`/`aparatosgim` y token de Meta copiado.

## Módulos nuevos

- Bots como flujos T8t: se eliminó el módulo `reception_bot`. El bot de recepción es ahora la plantilla instalable **Bot de recepción** de `T8t::Workflows::Templates`, accesible desde Super Admin → Flujos T8t y por cuenta en Workflows. Cada cuenta instala una copia editable, la prende o apaga por separado y ve sus ejecuciones. El motor de workflows suma nodos de horario de atención, etiquetado por palabras clave, respuesta de promociones de WordPress, asignación por turno y cambio de estado; el disparador de mensajes acepta bandejas y debounce, y las promociones viven en `T8t::Workflows::Promotions`.
- `unread_tab`: pestaña No leídos en la lista de conversaciones.
- `new_message_notifications`: notificación de escritorio del navegador cuando entra un mensaje de un cliente. Funciona con el CRM abierto, anclado o en segundo plano, sin configurar notificaciones push (VAPID). Opciones: `inbox_ids` (vacío = todas las bandejas) y `show_preview` (default `true`). No avisa salientes, notas privadas, mensajes que no son de contacto ni conversaciones `pending`; si la ventana está enfocada en la misma conversación tampoco avisa. La primera interacción pide permiso de notificaciones si todavía está en `default`. También muestra el contador de chats sin leer en el título de la pestaña, el favicon y el badge de la app instalada (`setAppBadge`), y en Chrome Android usa el service worker (`/sw.js`) para mostrar la notificación; en el celular sigue haciendo falta configurar Web Push (VAPID) para recibir avisos con la app cerrada. Además usa Web Push gratuito con las claves VAPID propias (`VapidService`, sin servicios pagos): al conceder el permiso el navegador se suscribe automáticamente y el listener `T8t::NewMessageNotificationListener` (dispatcher async) manda `T8t::NewMessagePushService` a las suscripciones `browser_push` de los miembros de la bandeja, con las mismas reglas de bandejas, preview y pending. El service worker `public/sw.js` muestra el push aunque el CRM esté cerrado y no duplica si la ventana ya está enfocada en esa conversación; en el celular conviene instalar el CRM como app (PWA) para que el sistema reciba los avisos con la app cerrada. El flag se expone en `GET /api/v1/accounts/:account_id/arroyo/features` como `new_message_notifications`.
- `marketing_templates`: crea plantillas de WhatsApp solo de categoría Marketing en Meta desde Chatwoot, con las reglas y límites del formulario de Meta (nombre, idioma, encabezado de texto fijo, cuerpo con variables posicionales o con nombre y ejemplos, pie y botones de respuesta rápida, URL, teléfono y copiar código). Muestra las instrucciones de Meta en la pantalla y las plantillas de Marketing de cada bandeja de WhatsApp Cloud API con su estado. Al crear una plantilla la envía a la API de Message Templates de Meta, sincroniza la metadata de la bandeja y las aprobadas quedan disponibles en el selector nativo de plantillas de las conversaciones de WhatsApp de Chatwoot. Crear y actualizar requiere administrador; cualquier usuario de la cuenta puede ver la lista y el módulo expone el flag `marketing_templates` en `GET /api/v1/accounts/:account_id/t8t/features`. Endpoints: `GET/POST /api/v1/accounts/:account_id/t8t/marketing_templates` y `POST .../marketing_templates/sync`. Viene apagado por defecto y sin opciones adicionales.
- `started_conversations`: panel de conversaciones iniciadas en el período y costo aproximado de Meta. Cuenta conversaciones creadas, iniciadas por el cliente, por el negocio y por plantilla de Marketing; estima el costo de los mensajes salientes entregados/leídos por categoría con tarifas configurables (default Argentina, USD, vigentes desde el 1/10/2026: Marketing 0,0618, Utilidad/Autenticación/Servicio 0,026 por mensaje entregado; primeros 1000 mensajes de servicio por número y mes gratis). Opciones del módulo: `inbox_ids` (vacío = todas las bandejas de WhatsApp), `currency`, `marketing_message_cost`, `utility_message_cost`, `authentication_message_cost`, `service_message_cost` y `free_service_messages_per_month`. Expone `GET /api/v1/accounts/:account_id/t8t/started_conversations?since=YYYY-MM-DD&until=YYYY-MM-DD` y el flag `started_conversations` en `/t8t/features`. Viene apagado por defecto. No descuenta ventanas gratis de anuncios Click-to-WhatsApp ni reemplaza la factura de Meta.
- `send_contacts`: botón de contacto en el editor de conversaciones de WhatsApp (Cloud API y 360dialog) para elegir un contacto agendado con teléfono y enviarlo como tarjeta de contacto nativa. Crea un mensaje saliente con adjunto `contact` y lo envía por el pipeline normal (`type: contacts`); en el historial se ve como contacto compartido. Requiere ventana de 24 h abierta y no aparece en notas privadas ni en otros canales. Endpoints: `GET /api/v1/accounts/:account_id/t8t/contact_messages/contacts?q=` y `POST /api/v1/accounts/:account_id/t8t/contact_messages` con `conversation_id` y `contact_id`. Expone el flag `send_contacts` en `/t8t/features`, viene apagado por defecto y se activa desde la grilla de Features de la cuenta.
