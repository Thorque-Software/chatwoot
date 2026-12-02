# Migración de la configuración de Arroyo a módulos

Objetivo: pasar de `Arroyo::Setting` (una fila JSONB con secciones mezcladas) a `Thorque::AccountConfig` (una fila JSONB con módulos y etiquetas), sin cambiar el comportamiento de Arroyo.

## 1. Forma objetivo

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
    "sales_panel": {
      "enabled": true,
      "agents_see_only_own": true,
      "hide_native_reports": false,
      "funnel_enabled": true,
      "funnel_board_enabled": true,
      "abandon_hours": 24,
      "info_labels": [],
      "inboxes": [],
      "seller_ids": [],
      "response_hours": 4,
      "lookback_days": 7,
      "legacy_balanced_assignment": false
    },
    "follow_ups": {
      "enabled": true,
      "aliases": []
    },
    "post_sale": {
      "enabled": true,
      "send_hour_local": 10,
      "skip_sundays": false,
      "stages": {},
      "rubros": [],
      "default_rubro": "generic",
      "delivery_timeout_hours": 6,
      "alert_user_ids": [],
      "alert_email": false
    },
    "window_nudge": {
      "enabled": false,
      "text": "",
      "morning_time": "08:30",
      "evening_time": "19:00",
      "skip_sundays": true,
      "margin_minutes": 30,
      "skip_labels": []
    },
    "ads_attribution": { "enabled": false },
    "email_marketing": {
      "enabled": false,
      "max_per_hour": 100,
      "max_per_day": 400,
      "footer_html": ""
    }
  }
}
```

`meta_ads_token` sigue siendo una columna cifrada en la tabla nueva.

## 2. Mapa de claves

| Config actual | Config nueva | Notas |
|---|---|---|
| `timezone` | `timezone` | Mismo valor |
| `window_keeper.*` | — | Sección muerta; no migrar |
| `agent_panel.enabled` | `modules.sales_panel.enabled` | Módulo |
| `agent_panel.agents_see_only_own` | `modules.sales_panel.agents_see_only_own` | — |
| `agent_panel.hide_native_reports` | `modules.sales_panel.hide_native_reports` | — |
| `agent_panel.funnel_enabled` | `modules.sales_panel.funnel_enabled` | Habilita oportunidades y embudo |
| `agent_panel.balanced_assignment_enabled` | `modules.sales_panel.legacy_balanced_assignment` | Temporal; luego pasa a `assignment` |
| `agent_panel.seller_ids` | `modules.sales_panel.seller_ids` | Luego también en `assignment` |
| `agent_panel.response_hours` | `modules.sales_panel.response_hours` | — |
| `agent_panel.lookback_days` | `modules.sales_panel.lookback_days` | — |
| `funnel_board.enabled` | `modules.sales_panel.funnel_board_enabled` | Subflag del panel |
| `funnel_board.abandon_hours` | `modules.sales_panel.abandon_hours` | — |
| `funnel_board.info_labels` | `modules.sales_panel.info_labels` | Lista de etiquetas informativas |
| `funnel_board.inboxes` | `modules.sales_panel.inboxes` | Lista de inboxes |
| `funnel_board.lost_label` | `labels.lost` | Arroyo conserva `noquierenada` |
| `funnel_board.repurchase_label` | `labels.repurchase` | Default `recompra` |
| `post_sale.trigger_label` | `labels.won` | Default `vendido` |
| `post_sale.enabled` | `modules.post_sale.enabled` | Módulo |
| `post_sale.send_hour_local` | `modules.post_sale.send_hour_local` | — |
| `post_sale.skip_sundays` | `modules.post_sale.skip_sundays` | — |
| `post_sale.stages.*` | `modules.post_sale.stages.*` | Permitir override de plantilla |
| `post_sale.delivery_timeout_hours` | `modules.post_sale.delivery_timeout_hours` | — |
| `post_sale.alert_user_ids` | `modules.post_sale.alert_user_ids` | — |
| `post_sale.alert_email` | `modules.post_sale.alert_email` | — |
| `follow_up.enabled` | `modules.follow_ups.enabled` | Módulo |
| `follow_up.aliases` | `modules.follow_ups.aliases` | Defaults vacíos |
| `funnel_board.window_nudge.enabled` | `modules.window_nudge.enabled` | Módulo |
| `funnel_board.window_nudge.text` | `modules.window_nudge.text` | — |
| `funnel_board.window_nudge.morning_time` | `modules.window_nudge.morning_time` | — |
| `funnel_board.window_nudge.evening_time` | `modules.window_nudge.evening_time` | — |
| `funnel_board.window_nudge.skip_sundays` | `modules.window_nudge.skip_sundays` | — |
| `funnel_board.window_nudge.margin_minutes` | `modules.window_nudge.margin_minutes` | — |
| `funnel_board.window_nudge.skip_labels` | `modules.window_nudge.skip_labels` | Usar roles de etiqueta |
| `ads_attribution.enabled` | `modules.ads_attribution.enabled` | Módulo |
| `meta_ads_token` | `meta_ads_token` | Misma columna cifrada |
| `email_marketing.*` | `modules.email_marketing.*` | Módulo |

## 3. Etiquetas

### 3.1 Roles

| Rol | Default clientes nuevos | Arroyo |
|---|---|---|
| `won` | `vendido` | `vendido` |
| `lost` | `no-interesado` | `noquierenada` |
| `lost_legacy` | `[]` | `["venta-perdida"]` |
| `follow_up` | `seguimiento` | `seguimiento` |
| `do_not_contact` | `no-contactar` | `no-contactar` |
| `cancelled` | `venta-cancelada` | `venta-cancelada` |
| `manual_follow_up` | `seguimiento-manual` | `seguimiento-manual` |
| `repurchase` | `recompra` | `recompra` |

### 3.2 Reglas

- `lost` acepta `lost_legacy` como equivalentes para métricas históricas.
- Los módulos de seguimiento, postventa y ventana usan `do_not_contact` y `cancelled` en lugar de strings.
- `follow_up` se usa para excluir de abandonadas y del aviso de ventana.
- `manual_follow_up` se usa para las alertas de postventa.
- `won` dispara la venta y la postventa.

### 3.3 Rename de Arroyo

No se hace ahora. n8n sigue leyendo `noquierenada` y `venta-perdida`. El script para pasar todo a `no-interesado` se prepara y se ejecuta cuando n8n se retire o se actualice:

1. Backup.
2. Dry-run con conteos por etiqueta.
3. Crear/asegurar `no-interesado`.
4. Reetiquetar conversaciones y contactos.
5. Recalcular `cached_label_list`.
6. Actualizar `labels.lost` y borrar `lost_legacy`.
7. Reportar y avisar a los vendedores.

## 4. Rubros y plantillas

### 4.1 Rubros

Configuración propuesta:

```json
{
  "rubros": [
    {
      "label": "bici",
      "key": "bike",
      "product": "una bicicleta",
      "post_sale_product": "tu bicicleta"
    },
    {
      "label": "aparatosgim",
      "key": "gym",
      "product": "equipamiento de gimnasio",
      "post_sale_product": "tu equipo"
    }
  ],
  "default_rubro": "generic",
  "generic_product": "lo que estabas viendo",
  "generic_post_sale_product": "tu producto"
}
```

- El código deja de comparar `bici`/`aparatosgim` a mano.
- `Arroyo::Commercial::TemplateService` y `PostSale::RegisterPurchaseService` leen el mapa.
- Los textos de producto salen de config, no de `config/locales/arroyo.es.yml`.

### 4.2 Plantillas

- `modules.post_sale.stages.d1/d7/d30.template` debe ser editable.
- Corregir `Arroyo::Setting#config`, que hoy fuerza las plantillas a los defaults.
- Arroyo migra sus valores actuales (`postventa_d1`, etc.).
- Clientes nuevos arrancan sin plantilla y el módulo no se puede prender hasta configurarlas.

## 5. Pasos de migración

### 5.1 Preparación

1. Tag y backup de la base.
2. Probar todo en staging con un dump de producción.
3. Confirmar que n8n sigue apuntando al portal y que las etiquetas no cambian.

### 5.2 Estructura

1. Crear `thorque_account_configs` con `account_id` único, `config` JSONB, `meta_ads_token` y timestamps.
2. Crear `Thorque::AccountConfig` con defaults, merge y validaciones.
3. Crear `Thorque::Modules::Registry` con las definiciones de los módulos actuales.
4. Hacer que `Arroyo::Setting` delegue en `Thorque::AccountConfig` (fachada temporal).
5. Mantener `arroyo_settings` como respaldo de solo lectura.

### 5.3 Datos

1. Leer cada fila de `arroyo_settings`.
2. Transformar con un mapper versionado.
3. Insertar en `thorque_account_configs`.
4. Comparar el “config efectivo” viejo contra el nuevo para cada módulo.
5. Reportar diferencias y abortar si hay alguna inesperada.

### 5.4 Corte

1. Deploy del código con la fachada.
2. Verificar que Arroyo funciona igual.
3. Marcar `arroyo_settings` como solo lectura.
4. Monitorear una semana.
5. En Fase 3.5, renombrar/eliminar.

## 6. Criterios de aceptación

- Arroyo mantiene el mismo comportamiento en panel, seguimientos, postventa, ventana y atribución.
- Super Admin puede prender/apagar cada módulo y el efecto se ve en la cuenta.
- La configuración de Arroyo ya no aparece en los ajustes del cliente.
- Los defaults de un cliente nuevo no contienen datos de Arroyo.
- n8n sigue funcionando sin cambios.
- Los tests de configuración, migración y acceso pasan.
- El config migrado se puede comparar contra el viejo y no hay diferencias no explicadas.

## 7. Rollback

- La tabla vieja queda intacta durante la validación.
- Si algo falla, se puede volver a la imagen anterior y a `arroyo_settings`.
- El deploy anterior sigue disponible por tag inmutable.
- No se borra nada hasta que la Fase 3.5 esté validada.
