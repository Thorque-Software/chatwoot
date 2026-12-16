# Checklist de puesta en marcha de Disden en Thorque CRM

Actualizado: 2026-12-16.

Este documento resume el estado de la checklist de Disden, los instructivos para
el cliente y la configuración sugerida de la cuenta. Lo que depende de accesos a
producción o de datos del cliente queda marcado como **pendiente de aplicar**.

## Estado de la checklist

| # | Ítem | Estado | Dónde / qué falta |
| --- | --- | --- | --- |
| 1 | Poner mensaje de bienvenida (default) | Activo | El equipo confirmó que el mensaje default ya está activo. |
| 2 | Poner mensaje de ausencia (no disponible) | Activo | El equipo confirmó que el mensaje de no disponible ya está activo. |
| 3 | Instructivo para crear plantillas | Hecho | [instructivos/crear-plantillas-whatsapp.md](./instructivos/crear-plantillas-whatsapp.md). |
| 4 | Plantillas | Pendiente de carga en la interfaz | Las plantillas se cargan desde **Plantillas de Meta → Nueva plantilla** cuando se definan los textos. |
| 5 | Módulo para ver conversaciones iniciadas (1000) | Hecho | Módulo `started_conversations` con `free_service_messages_per_month: 1000` por defecto. El total cuenta las conversaciones iniciadas por el cliente o por marketing (no las iniciadas manualmente por el negocio). El equipo indica que probablemente ya esté prendido para Disden; confirmar en Super Admin. |
| 6 | Instructivo de Conversaciones iniciadas | Hecho | [instructivos/conversaciones-iniciadas.md](./instructivos/conversaciones-iniciadas.md). |
| 7 | Contactos de la empresa con atención humana siempre | Resuelto por el equipo | Los contactos humanos internos ya se habían cambiado de estado. |
| 8 | Instructivo de difusiones | Hecho | [instructivos/crear-difusiones.md](./instructivos/crear-difusiones.md). Requiere habilitar las funciones Campañas y Campañas de WhatsApp en la cuenta, plantillas aprobadas y contactos etiquetados. |
| 9 | Copia de seguridad | No hace falta | El equipo confirmó que no hace falta por ahora. |
| 10 | Re-entrenar el bot y coordinar puesta en marcha | En espera | Falta fecha con Disden y el material/ajustes del bot. El bot ahora es el flujo **Bot de recepción** de Super Admin → Flujos T8t: se instala en la cuenta, se configuran sus nodos (asesores, rubros, horario, mensajes y promociones), se prueba y se prende o apaga desde Workflows. |

## Flujo del bot (Super Admin → Flujos T8t)

El bot ya no es un módulo aparte: es un **flujo T8t** editable.

1. Entrá a **Super Admin → Flujos T8t** o a la cuenta de Disden → **Workflows**.
2. Hacé clic en **Bot de recepción** dentro de **Instalar un flujo**.
3. Se crea una copia editable del flujo con nodos de mensaje entrante, etiquetado
   por rubro, bienvenida, promociones, localidad, espera, horario de atención y
   asignación por turno.
4. Editá cada nodo:
   - Mensajes de bienvenida, localidad y ausencia.
   - Asesores y presentaciones en **Asignar asesor por turno**.
   - Rubros en **Etiquetar por palabras clave**.
   - Horario en **Horario de atención**.
   - Promociones de WordPress en **Responder promociones**.
   - Bandejas y debounce en **Mensaje entrante**.
5. Usá **Probar**, revisá las ejecuciones y después **Activá** o **Pausá** el
   flujo desde Workflows o desde Flujos T8t. El interruptor queda guardado en el
   workflow de cada cuenta.

### Plantillas de Meta

Prender `enabled: true`. Las plantillas se cargan desde la interfaz
(**Plantillas de Meta → Nueva plantilla**) cuando se definan los textos.

### Conversaciones iniciadas

Prender `enabled: true` si no está prendido. Dejar `inbox_ids: []` para incluir
todas las bandejas de WhatsApp y mantener `free_service_messages_per_month: 1000`.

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

### Difusiones

Para crear difusiones hay que habilitar las funciones **Campañas** y
**Campañas de WhatsApp** en la cuenta de Disden. La audiencia se arma con
etiquetas aplicadas a los contactos. El paso a paso está en
[instructivos/crear-difusiones.md](./instructivos/crear-difusiones.md).

## Pendientes operativos

1. Instalar y configurar el flujo **Bot de recepción** en la cuenta de Disden
   con los textos finales y los días/horarios de atención.
2. Confirmar asesores reales (IDs de usuario) y sus presentaciones.
3. Confirmar que **Conversaciones iniciadas** y **Plantillas de Meta** estén
   prendidos en la cuenta de Disden.
4. Cargar las plantillas desde la interfaz cuando estén definidos los textos que
   Meta acepte.
5. Habilitar Campañas y Campañas de WhatsApp: pendiente, el equipo lo coordina.
6. Re-entrenar el bot y coordinar la puesta en marcha con Disden.
