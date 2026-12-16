# Conversaciones iniciadas: cómo verlo y cómo modificarlo

El módulo **Conversaciones iniciadas** muestra cuántas conversaciones se
iniciaron en un período y cuánto costaron aproximadamente los mensajes de
WhatsApp según las tarifas de Meta.

## Cómo verlo

1. Ingresá a Thorque CRM con un usuario administrador o agente.
2. En el menú lateral, abrí **Conversaciones iniciadas**.
3. Elegí el período en el selector:
   - Hoy
   - Ayer
   - Últimos 7 días
   - Este mes
   - Mes pasado
   - Personalizado (elegí desde y hasta)
4. Usá **Actualizar** para recargar los datos.

### Qué muestra cada tarjeta

| Tarjeta | Qué significa |
| --- | --- |
| Conversaciones iniciadas | Conversaciones iniciadas por el cliente o por una plantilla de Marketing. No cuenta las conversaciones donde el negocio mandó primero un mensaje manual. |
| Iniciadas por el cliente | Conversaciones donde el primer mensaje fue del contacto. |
| Iniciadas por marketing | Conversaciones donde el primer mensaje saliente fue una plantilla de Marketing. |
| Mensajes entregados facturables | Mensajes salientes entregados o leídos que se cobran. |
| Costo aprox. Meta | Costo estimado según las tarifas configuradas. Incluye el promedio por conversación. |

### Desglose de costos

La tabla **Desglose** separa los mensajes entregados y leídos por categoría:

- **Marketing**: USD 0,0618 por mensaje entregado.
- **Utilidad**: USD 0,026 por mensaje entregado.
- **Autenticación**: USD 0,026 por mensaje entregado.
- **Servicio**: USD 0,026 por mensaje entregado. Los primeros **1000 mensajes
  de servicio por número y por mes calendario son gratis**.

Tarifas de Argentina vigentes desde el 1/10/2026, configurables por cuenta.

La tabla **Por número** muestra la misma información separada por bandeja de
WhatsApp.

> Meta cobra por mensaje entregado, no por conversación iniciada. El costo del
> panel es aproximado: no descuenta ventanas gratis de anuncios
> Click-to-WhatsApp ni reemplaza la factura real de Meta.

## Cómo modificarlo

La configuración del módulo se cambia desde el **Super Admin de Thorque CRM**:

1. Ingresá al Super Admin y abrí la cuenta de Disden.
2. Entrá a **Módulos**.
3. Ubicá la tarjeta **Conversaciones iniciadas**.
4. Para mostrarlo u ocultarlo, usá el interruptor **Prendido**.
5. Para cambiar las opciones, editá el JSON avanzado y guardá con el botón de
   la tarjeta.

Ejemplo de configuración:

```json
{
  "inbox_ids": [],
  "currency": "USD",
  "marketing_message_cost": 0.0618,
  "utility_message_cost": 0.026,
  "authentication_message_cost": 0.026,
  "service_message_cost": 0.026,
  "free_service_messages_per_month": 1000
}
```

### Qué significa cada opción

- `inbox_ids`: IDs de las bandejas de WhatsApp que se incluyen. Vacío (`[]`)
  incluye todas las bandejas de WhatsApp de la cuenta.
- `currency`: moneda que se muestra en el panel. Por defecto `USD`.
- `marketing_message_cost`, `utility_message_cost`,
  `authentication_message_cost`, `service_message_cost`: tarifa por mensaje
  entregado en la moneda elegida.
- `free_service_messages_per_month`: cantidad de mensajes de servicio gratis
  por número y por mes calendario. **Valor por defecto: 1000.**

El JSON se fusiona con la configuración guardada: si cambiás un valor, reemplazalo
en lugar de borrar la clave. Los IDs de bandejas se ven en la sección **Bandejas**
de la misma pantalla de Módulos.
