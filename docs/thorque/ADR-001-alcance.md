# ADR-001 — Alcance y arquitectura del portal Thorque

- Estado: aceptado
- Fecha: 2026-12-02
- Contexto: fork de Chatwoot 4.14.2 con el código de Arroyo; se quiere un portal multi-cliente con módulos configurables.

## Contexto

El fork `Thorque-Software/chatwoot`, rama `arroyo/main`, es Chatwoot 4.14.2 más el código de Arroyo. Hoy tiene una sola cuenta y una configuración monolítica (`Arroyo::Setting`) que mezcla funciones, valores de Arroyo y decisiones de producto.

El objetivo es que Thorque pueda prender, apagar y configurar módulos por cliente sin tocar código, usando el panel de Super Admin que ya existe.

## Decisiones

### 1. Alcance de esta etapa

Se implementan las fases 0, 1, 2 y 3:

- Fase 0: baseline, inventario y decisiones.
- Fase 1: infraestructura sobre el servidor actual, S3, staging, backups y monitoreo.
- Fase 2: migración de Arroyo a `chat.thorque.com.ar`, con alias `chatarroyo.thorque.com.ar`.
- Fase 3: configuración por módulos desde Super Admin y migración de la configuración de Arroyo.

Quedan fuera: marca Thorque/PWA, reparto de conversaciones, bots + IA, Instagram y uso/costos.

### 2. El panel es el Super Admin existente

No se construye un panel nuevo. Se agrega una pantalla de módulos al detalle de cuenta del Super Admin:

- `SuperAdmin::AccountModulesController` con `show` y `update`.
- Autenticación con `authenticate_super_admin!`.
- UI generada desde el registro de módulos.
- La configuración de Arroyo se elimina de los ajustes del cliente.

“Entrar a una cuenta” sigue usando el flujo existente de Super Admin (impersonación o membresía de staff, a definir más adelante).

### 3. Los módulos son de primera clase

Se crea `Thorque::Modules::Registry` como fuente de verdad. Cada módulo declara:

- clave, nombre, descripción y canales;
- defaults y campos de UI;
- validaciones;
- dependencias reales;
- si está disponible o es “próximamente”.

La configuración se guarda en `thorque_account_configs.config` (JSONB, una fila por cuenta) con esta forma:

```json
{
  "version": 1,
  "timezone": "America/Argentina/Buenos_Aires",
  "labels": { "won": "vendido", "lost": "no-interesado" },
  "modules": {
    "sales_panel": { "enabled": true },
    "follow_ups": { "enabled": false },
    "post_sale": { "enabled": false },
    "window_nudge": { "enabled": false },
    "ads_attribution": { "enabled": false },
    "email_marketing": { "enabled": false }
  }
}
```

El gating se centraliza en `account.thorque_module_enabled?(:post_sale)`.

Se usa el patrón expand/contract:

1. Crear la tabla nueva.
2. Migrar los datos.
3. Mantener `arroyo_settings` como respaldo de solo lectura.
4. Renombrar/eliminar en la Fase 3.5.

`Arroyo::Setting` queda como fachada temporal que delega en `Thorque::AccountConfig`, para no cambiar los 35 llamadores de golpe.

### 4. Etiquetas

- Los roles de etiqueta se guardan en `labels` y los módulos los referencian.
- Para Arroyo, `lost` sigue siendo `noquierenada` (y `venta-perdida` como histórica) hasta retirar n8n.
- Los clientes nuevos arrancan con `no-interesado`.
- El rename de las etiquetas de Arroyo se hace cuando n8n deje de usarlas, con script y backup.

### 5. Nombres

- El código nuevo usa `Thorque::`.
- El código existente de Arroyo se mantiene con su namespace actual durante la Fase 3.
- El rename completo (`Arroyo::` → `Thorque::`, `arroyo_*` → `thorque_*`, rutas e i18n) se hace en la Fase 3.5, con la configuración ya validada.

### 6. Infraestructura

- Se reutiliza el servidor donde hoy se deploya `chatarroyo`; no se crea un servidor nuevo.
- Se reutiliza el action y las claves de GitHub existentes.
- Se agrega S3 para adjuntos, backups, staging y monitoreo.
- La capacidad actual (2 CPU / 7 GB compartidos con arroyo-back, arroyo-front, n8n y nginx) es un riesgo para 4 clientes. Se debe medir y planificar un resize antes del alta de clientes nuevos.

### 7. Upgrade de Chatwoot

Queda diferido. El análisis de solo lectura dio:

- 1.012 commits upstream desde 4.14.2;
- 6.043 archivos tocados;
- 12 conflictos directos en un merge simulado;
- conflicto estructural en i18n (upstream eliminó los índices por locale).

No es un merge imposible, pero sí un proyecto de regresión completo. Se hace después de validar la configuración por módulos.

## Consecuencias

### Positivas

- No se agrega un panel ni un login nuevo.
- La configuración por cliente queda centralizada y auditable.
- La migración de Arroyo es incremental y reversible.
- n8n sigue funcionando durante la transición.
- El upgrade queda aislado, sin mezclarse con los módulos.

### Negativas / riesgos

- La configuración sigue en un JSONB grande; si crece mucho, habrá que pasar a filas por módulo.
- El servidor actual puede quedar corto para 4 clientes.
- Mantener `Arroyo::Setting` como fachada agrega una capa temporal.
- No renombrar las etiquetas de Arroyo deja una inconsistencia temporal con el estándar nuevo.

## Seguimientos

- Relevar el servidor y el job de deploy actual.
- Definir proveedor de S3 y ubicación de staging.
- Validar que un `SuperAdmin` pueda operar en el dashboard con `AccountUser`; si no, definir impersonación.
- Medir capacidad antes del alta de clientes.
- Preparar el script de rename de etiquetas para cuando n8n se retire.
