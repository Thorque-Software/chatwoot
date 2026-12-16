# Cómo crear difusiones (campañas de WhatsApp)

Las difusiones se hacen con **Campañas de WhatsApp** de Thorque CRM: se elige
una plantilla aprobada por Meta, una audiencia de contactos y una fecha de envío.
La campaña se envía una sola vez a todos los contactos que coincidan con las
etiquetas elegidas.

## Requisitos previos

- Usuario **administrador**.
- Funciones **Campañas** y **Campañas de WhatsApp** habilitadas para la cuenta
  (las habilita Thorque desde Super Admin).
- Una bandeja de **WhatsApp Cloud API** configurada.
- Al menos una **plantilla aprobada por Meta** en esa bandeja. Si todavía no
  tenés una, creala desde **Plantillas de Meta** (ver
  [crear plantillas](./crear-plantillas-whatsapp.md)).
- Los contactos cargados con **teléfono** y con la **etiqueta** que va a usar la
  campaña. La audiencia se arma con etiquetas aplicadas a los contactos, no a las
  conversaciones.
- Los contactos tienen que haber aceptado recibir mensajes. Las plantillas de
  Marketing se cobran y Meta puede rechazar o limitar envíos sin consentimiento.

## Paso a paso

### 1. Preparar la audiencia

1. En el menú lateral, abrí **Contactos**.
2. Buscá o filtrá los contactos que van a recibir la difusión.
3. Seleccionalos y aplicá una etiqueta con **Etiquetar** (por ejemplo
   `difusion_navidad`). Otra opción es etiquetarlos desde la ficha de cada
   contacto.
4. Verificá que esos contactos tengan teléfono cargado. Los contactos sin
   teléfono se saltean.

### 2. Crear la campaña

1. En el menú lateral, abrí **Campañas → WhatsApp**.
2. Hacé clic en **Crear campaña**.
3. Completá el formulario:
   - **Título**: nombre interno de la difusión, por ejemplo
     `Navidad 2026 - clientes activos`.
   - **Bandeja de WhatsApp**: elegí el número por el que sale el envío.
   - **Plantilla**: elegí una plantilla aprobada de esa bandeja. Se muestra la
     vista previa; si la plantilla tiene variables, completá el valor de cada una.
   - **Audiencia**: seleccioná una o más etiquetas. Se enviará a los contactos
     que tengan **cualquiera** de las etiquetas elegidas.
   - **Programar hora**: fecha y hora del envío. Tiene que ser una fecha futura.
4. Revisá el resumen y hacé clic en **Crear**.

### 3. Seguimiento

La lista de campañas muestra el estado:

- **Programado**: todavía no salió; espera la fecha elegida.
- **Procesando**: está enviando los mensajes.
- **Completado**: terminó el envío.

Una campaña enviada no se puede editar. Si una campaña programada ya no se usar,
se puede eliminar desde la lista antes de que se ejecute.

## Buenas prácticas

- Probar primero con una etiqueta de prueba (por ejemplo `prueba_difusion`) y
  pocos contactos propios.
- Revisar el texto y los ejemplos de la plantilla antes de que Meta la apruebe.
- No usar difusiones para responder consultas: para eso está la conversación.
- Para medir el volumen y el costo aproximado de los envíos, revisá
  **Conversaciones iniciadas**.
- Las difusiones usan plantillas aprobadas y se cobran según la categoría de la
  plantilla. Confirmá con Thorque las tarifas y el consentimiento antes de
  enviar a toda la base.
