# Inventario Fase 0 — fork Arroyo

Relevamiento de solo lectura sobre `origin/arroyo/main`.

## 1. Baseline

| Dato | Valor |
|---|---|
| Rama | `feat/thorque-fase-0` (desde `origin/arroyo/main`) |
| Commit | `ed05e0899` — `perf(arroyo): stop the seller panel report from timing out` |
| Base upstream | `bec795f76` — Chatwoot `4.14.2`, 10/06/2026 |
| Tag local | `arroyo-baseline-2026-12-02` |
| `origin/arroyo/dev` | 23 commits atrás de `main`, sin commits propios |

## 2. Volumen del código

| Categoría | Cantidad |
|---|---|
| Rutas con “arroyo” | 231 |
| Archivos en `app/` | 136 |
| Archivos en `app/javascript/` | 59 |
| Specs | 42 |
| Docs | 32 |
| Migraciones | 8 |
| Tablas `arroyo_*` | 9 |
| Llamadas a `Arroyo::Setting.for` | 35 en 27 archivos |
| Referencias totales a `Arroyo::Setting` | 44 en 33 archivos |

## 3. Cambios al núcleo

### 3.1 Archivos con marca `ARROYO:`

26 marcas en 11 archivos:

| Archivo | Qué hace |
|---|---|
| `app/dispatchers/async_dispatcher.rb` | Registra `AssignmentListener` y `PostSaleDeliveryListener` |
| `app/dispatchers/sync_dispatcher.rb` | Registra `CommercialListener` y `PostSaleListener` |
| `app/services/whatsapp/incoming_message_base_service.rb` | Llama a `Ads::ReferralRecorderService` |
| `app/javascript/dashboard/components-next/sidebar/Sidebar.vue` | Menú del panel, seguimientos, ventanas, postventa y ajustes |
| `app/javascript/dashboard/routes/dashboard/settings/settings.routes.js` | Ruta de ajustes de Arroyo |
| `app/javascript/dashboard/routes/dashboard/dashboard.routes.js` | Rutas del panel |
| `app/javascript/dashboard/routes/dashboard/conversation/ContactPanel.vue` | Muestra el anuncio de Meta |
| `app/javascript/dashboard/i18n/locale/es/index.js` | Importa textos de Arroyo |
| `app/javascript/dashboard/i18n/locale/en/index.js` | Ídem inglés |
| `config/routes.rb` | `draw :arroyo` |
| `config/schedule.yml` | Tres jobs de Arroyo |

### 3.2 Cambios al núcleo sin marca

| Archivo | Qué hace | Riesgo |
|---|---|---|
| `config/cable.yml` | Agrega `reconnect_attempts` a Action Cable | Se pierde en un upgrade si no se marca |
| `config/initializers/actioncable.rb` | Excluye `:reconnect_attempts` del publisher | Ídem |
| `config/routes/arroyo.rb` | Archivo nuevo de rutas | Hay que moverlo/renombrarlo |
| `db/schema.rb` | Generado por las migraciones | No editar a mano |

### 3.3 Tooling

- `.github/workflows/publish_arroyo_ghcr.yml`: build y push a GHCR en cada push a `arroyo/main`.
- `.dockerignore`, `.gitignore`, `AGENTS.md`.

## 4. Modelo de configuración actual

`Arroyo::Setting` es una fila por cuenta:

```text
arroyo_settings
  id, account_id (unique), config (jsonb), meta_ads_token (text cifrado), timestamps
```

Los defaults viven en `app/models/arroyo/setting.rb` y `app/models/arroyo/funnel_board_config.rb`. Se hace un deep merge con lo guardado.

### 4.1 Secciones y claves

| Sección | Claves |
|---|---|
| `timezone` | zona IANA |
| `window_keeper` | **muerta**: solo defaults/validaciones, sin consumidor |
| `agent_panel` | `enabled`, `agents_see_only_own`, `hide_native_reports`, `funnel_enabled`, `balanced_assignment_enabled`, `seller_ids`, `response_hours`, `lookback_days` |
| `follow_up` | `enabled`, `aliases` |
| `post_sale` | `enabled`, `trigger_label`, `send_hour_local`, `skip_sundays`, `stages.d1/d7/d30` (`days`, `template`), `delivery_timeout_hours`, `alert_user_ids`, `alert_email` |
| `funnel_board` | `enabled`, `abandon_hours`, `lost_label`, `repurchase_label`, `info_labels`, `inboxes`, `window_nudge` (`enabled`, `text`, `morning_time`, `evening_time`, `skip_sundays`, `margin_minutes`, `skip_labels`) |
| `ads_attribution` | `enabled` |
| `email_marketing` | `enabled`, `max_per_hour`, `max_per_day`, `footer_html` |
| columna | `meta_ads_token` |

### 4.2 Validaciones relevantes

- `agent_panel.funnel_enabled` exige vendedores configurados.
- `balanced_assignment_enabled` exige `funnel_enabled`.
- `follow_up.enabled` exige `funnel_enabled`.
- `funnel_board.enabled` exige `agent_panel.funnel_enabled`.
- `post_sale` exige un destinatario de alerta por cada número de WhatsApp.
- `funnel_board.window_nudge` exige `morning_time < evening_time`.

Varias de estas dependencias son artificiales y conviene revisarlas en el marco de módulos.

## 5. Valores de Arroyo hardcodeados

### 5.1 Etiquetas

| Valor | Dónde | Destino |
|---|---|---|
| `venta-perdida` | `funnel_board_config`, `follow_up_message_service`, `follow_up_schedule`, `window_nudge_service`, `post_sale_purchase` | Rol `lost` (histórico) |
| `noquierenada` | `funnel_board_config` default | Rol `lost` de Arroyo |
| `no-contactar` | `setting`, `post_sale_purchase`, `follow_up_message_service`, `follow_up_schedule`, `window_nudge_service`, `register_purchase_service` | Rol `do_not_contact` |
| `venta-cancelada` | `post_sale_purchase`, `follow_up_message_service`, `follow_up_schedule`, `window_nudge_service` | Rol `cancelled` |
| `seguimiento-manual` | `post_sale/alert_service`, `post_sale/label_service` | Rol `manual_follow_up` |
| `vendido` | `post_sale.trigger_label` default | Rol `won` |
| `seguimiento` | `funnel_board.window_nudge.skip_labels` default | Rol `follow_up` |
| `recompra` | `funnel_board.repurchase_label` default | Rol `repurchase` |
| `cotizado`, `cuota`, `turnotaller` | `funnel_board.info_labels` | Etiquetas informativas configurables |

### 5.2 Plantillas y rubros

| Valor | Dónde | Destino |
|---|---|---|
| `postventa_d1`, `postventa_d7`, `postventa_d30` | `post_sale.stages.*.template` | Config por cliente; hoy `#config` fuerza los defaults |
| `bici` → `bike` | `commercial/template_service`, `post_sale/register_purchase_service` | Mapa de rubros configurable |
| `aparatosgim` → `gym` | ídem | Ídem |
| `generic` | ídem | Ídem |
| Productos (`una bicicleta`, `tu bicicleta`, etc.) | `config/locales/arroyo.es.yml` | Config por cliente o defaults neutros |

### 5.3 Nombres y textos

- `Julieta Peralta` / `Marcos Peralta` en `follow_up.aliases` defaults.
- Textos de ejemplo en `arroyo.json` (ayuda de alias).
- Comentarios y specs con nombres de Arroyo (no afectan producción, pero conviene limpiar).

## 6. Claves persistidas

| Tabla | Clave | Uso |
|---|---|---|
| `messages.content_attributes` | `arroyo_kind` | Distingue postventa, seguimiento, ventana |
| `messages.content_attributes` | `arroyo_opportunity_reference` | Vincula mensaje con oportunidad |
| `messages.content_attributes` | `arroyo_step` | Etapa del seguimiento |
| `conversations.custom_attributes` | `seguimiento_envios` | Contador de envíos |
| `conversations.custom_attributes` | `seguimiento_ultimo_envio` | Fecha del último envío |
| `conversations.custom_attributes` | `seguimiento_ultimo_envio_ts` | Timestamp del último envío |

n8n lee y escribe parte de estas claves. Cualquier rename debe coordinarse o mantener lectura compatible.

## 7. UI y rutas

| Elemento | Ruta / archivo | Acción en Fase 3 |
|---|---|---|
| Panel de vendedores | `/arroyo/panel` | Se mantiene; nombre visible pasa a módulo |
| Seguimientos | `/arroyo/seguimientos` | Se mantiene |
| Ventanas | `/arroyo/ventanas` | Se mantiene |
| Postventa | `/arroyo/postventa` | Se mantiene |
| Ajustes de Arroyo | `/settings/arroyo` | **Se elimina de la vista del cliente** |
| Menú de ajustes | `Sidebar.vue` | Se quita el ítem de Arroyo |
| Features | `/api/v1/accounts/:id/arroyo/features` | Se mantiene como endpoint de solo lectura |

## 8. Jobs y automatizaciones

| Job | Cron | Función |
|---|---|---|
| `Arroyo::Commercial::FollowUpJob` | 10:00 ART | Seguimientos comerciales |
| `Arroyo::Commercial::WindowNudgeJob` | cada 15 min | Aviso antes del cierre de ventana |
| `Arroyo::PostSale::WatchdogJob` | cada 30 min | Supervisa entrega y programación de postventa |

## 9. Modelos, servicios y listeners

- Modelos: `Setting`, `Opportunity`, `OpportunityEvent`, `AssignmentEvent`, `FollowUp`, `PostSalePurchase`, `FunnelBoardConfig`.
- Servicios: ~50, agrupados en `ads`, `agent_panel`, `commercial`, `post_sale`.
- Listeners: `AssignmentListener`, `CommercialListener`, `PostSaleListener`, `PostSaleDeliveryListener`.
- Controladores: `settings`, `features`, `agent_panel`, `board`, `commercial`, `follow_ups`, `post_sale`.

## 10. Código muerto o dudoso

| Elemento | Evidencia | Acción |
|---|---|---|
| Tablas `arroyo_social_channels`, `arroyo_social_comments`, `arroyo_social_replies` | Solo aparecen en migración y schema; no hay modelos/controladores/servicios | Eliminar en Fase 3.5 |
| Sección `window_keeper` | Solo defaults y validaciones; el aviso real es `funnel_board.window_nudge` | No migrar |
| `balanced_assignment_enabled` | Solo se usa como guardia del endpoint `assign` | Mantener temporalmente; mover al módulo de reparto |
| `hide_native_reports` | Oculta reportes nativos desde el sidebar | Mantener como opción del panel |

## 11. Tests existentes

42 specs, entre ellos:

- `spec/models/arroyo/setting_spec.rb`
- `spec/controllers/api/v1/accounts/arroyo/*`
- `spec/services/arroyo/commercial/*`
- `spec/services/arroyo/post_sale/*`
- `spec/jobs/arroyo/*`
- `spec/listeners/arroyo/*`
- `spec/policies/arroyo/setting_policy_spec.rb`
- `spec/configs/arroyo_schedule_spec.rb`

La Fase 3 debe sumar specs de:

- defaults y validaciones por módulo;
- migración de config;
- acceso solo Super Admin;
- gating de módulos;
- regresión de Arroyo.

## 12. Infraestructura y deploy (relevado 2026-12-02)

Detalle completo en [INFRA-ACTUAL-Y-FASE-1.md](INFRA-ACTUAL-Y-FASE-1.md).

| Tema | Estado |
|---|---|
| Servidor | `arroyofitness`, Ubuntu 24.04, 2 vCPU, 7.8 GiB RAM, 96 GB disco; comparte con arroyo-back, arroyo-front, n8n y nginx |
| Imagen | Build en GitHub Actions (`publish_arroyo_ghcr.yml`) con tags `latest` y `$SHA`; el deploy usa `latest` |
| Deploy | `Thorque-Software/arroyo-back`, workflow `Production deploy`, job `deploy-chatwoot` |
| Compose | `/home/ubuntu/chatwoot/docker-compose.yaml`; se copia desde `arroyo-back/infra/chatwoot/docker-compose.yaml` |
| Storage | `ACTIVE_STORAGE_SERVICE=local`; S3 vacío |
| Adjuntos | 30 GB, 41.020 archivos en `chatwoot_storage_data` |
| Base | `chatwoot_production`, 412 MB; Postgres 16.14 con pgvector |
| Redis | 8.8.4, sin password, bind a `127.0.0.1` |
| Dominio | `chatarroyo.thorque.com.ar` por Cloudflare; `chat.thorque.com.ar` apunta a otra IP |
| n8n | Corre en el mismo servidor, puerto 5678, Cloudflare `n8narroyo.thorque.com.ar` |
| Staging | No hay staging activo; `chatwoot.arroyo.thorque.com.ar` no tiene DNS y apunta al puerto 8004 |
| Backups | Solo dumps predeploy en `/home/ubuntu/backup`, últimos 5, en el mismo disco; sin cron |
| Monitoreo | Sin evidencia de Sentry, uptime ni métricas |

## 13. Riesgos detectados

1. **Backups:** solo hay dumps predeploy en el mismo disco, sin cron ni copia fuera del servidor. Es el riesgo más grave.
2. **Capacidad:** 2 vCPU / 7.8 GiB compartidos es poco para 4 clientes y para el embudo de 30 días.
3. **Deploy mutable y acoplado:** el job de `arroyo-back` deploya `chatwoot:latest` en cada push a `main`; no hay tag inmutable ni healthcheck de Chatwoot.
4. **Storage local:** 30 GB de adjuntos en el servidor; migrar a S3 sin checksums ni rollback puede perder archivos.
5. **TLS:** Cloudflare termina TLS y el origen escucha HTTP en el puerto 80; evaluar Full (strict).
6. **Firewall:** UFW inactivo.
7. **n8n acoplado:** etiquetas y atributos persistidos se comparten; no renombrar sin coordinación.
8. **Action Cable:** el fix de reconexión no está marcado y se puede perder en un upgrade.
9. **Config monolítica:** `Arroyo::Setting#config` fuerza plantillas y mezcla módulos; hay que corregirlo.
10. **Dependencias artificiales:** `funnel_board` exige `agent_panel`; `follow_up` exige `funnel_enabled`.
11. **Sin staging:** no hay entorno seguro para probar migraciones ni envíos.

## 14. Preguntas abiertas para Fase 1

- ¿Dónde está el compose real y el `.env` del servidor?
- ¿El deploy de `arroyo-back` usa `latest` o un SHA?
- ¿Hay backups automáticos hoy? ¿Dónde se guardan?
- ¿Hay staging? ¿Se puede usar el mismo servidor o hace falta otro?
- ¿Qué proveedor de S3/R2 se va a usar?
- ¿Se puede resize del servidor antes de sumar clientes?
- ¿Quién administra DNS, nginx y los webhooks de Meta?
