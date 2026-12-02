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
- La pantalla tiene un switch por módulo y un editor JSON para la configuración avanzada; la cuenta tiene timezone y etiquetas.
- Se elimina la ruta, el controlador, la política, la vista y el menú de `Ajustes → Arroyo`.
- Se eliminan los componentes Vue de configuración de Arroyo.
- Specs: 194 ejemplos, 0 fallas (incluye toda la suite de Arroyo y la nueva pantalla de Super Admin).

Pendiente para una próxima iteración:

- Reemplazar el editor JSON por formularios generados desde el registro de módulos.
- Portar las validaciones del modelo viejo al modelo nuevo.
- Migrar los valores hardcodeados de etiquetas, plantillas y rubros (Corte 3).

## Corte 3 — Valores de Arroyo a configuración

- Etiquetas por rol en todos los servicios.
- Plantillas y rubros por cliente.
- Aliases de vendedores sin defaults de Arroyo.
- Eliminación de `window_keeper` y de las tablas `arroyo_social_*`.

## Estado

- Corte 1: implementado en la rama `feat/thorque-modules`. Specs y backfill probados contra Postgres de prueba.
- Corte 2: implementado en la misma rama. La suite de Arroyo y la pantalla de Super Admin pasan (194 ejemplos).
- Corte 3: pendiente (etiquetas, plantillas y rubros hardcodeados).
