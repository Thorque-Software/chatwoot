# Cómo crear plantillas de WhatsApp en Thorque CRM

Guía para crear, revisar y enviar plantillas de WhatsApp desde **Plantillas de Meta**.
Las plantillas son necesarias para iniciar conversaciones fuera de la ventana de
24 horas y para las difusiones (campañas).

## Antes de empezar

- Se necesita un usuario **administrador** para crear plantillas y actualizar la
  lista desde Meta. Cualquier agente puede enviar las plantillas aprobadas desde
  una conversación.
- La cuenta tiene que tener una bandeja de **WhatsApp Cloud API** con el token de
  Meta y la cuenta de WhatsApp Business configurados.
- El módulo **Plantillas de Meta** tiene que estar prendido para la cuenta (lo
  prende Thorque desde Super Admin → Cuenta → Módulos).
- Las plantillas que se crean acá son siempre de categoría **MARKETING**. Meta
  puede recategorizarlas durante la revisión.
- Meta revisa cada plantilla. Puede tardar hasta **24 horas** y respondemos
  actualizando la lista.

## Reglas de Meta que aplica el formulario

| Campo | Regla |
| --- | --- |
| Nombre | Minúsculas, números y guion bajo (`promo_nuevo_producto`). Hasta 512 caracteres. |
| Idioma | Código de Meta, por ejemplo `es_AR`. El texto y los ejemplos tienen que estar en ese idioma. |
| Categoría | Siempre `MARKETING` en este módulo. |
| Encabezado | Opcional. Texto fijo de hasta 60 caracteres, sin variables. |
| Cuerpo | Obligatorio, hasta 1024 caracteres. |
| Variables | Con nombre (`{{nombre}}`) o posicionales (`{{1}}`, `{{2}}`). No pueden ir al principio ni al final. |
| Ejemplos | Cada variable necesita un ejemplo en el idioma de la plantilla. |
| Pie | Opcional, hasta 60 caracteres, sin variables. |
| Botones | Hasta 10 en total: 10 respuestas rápidas, 2 URL, 1 teléfono y 1 copiar código. Las respuestas rápidas van agrupadas. |

## Paso a paso

1. Ingresá a Thorque CRM con un usuario administrador.
2. En el menú lateral, abrí **Plantillas de Meta**.
3. Elegí la **bandeja de WhatsApp** en el selector de arriba.
4. Hacé clic en **Nueva plantilla** y completá:
   - Nombre (por ejemplo `promo_nuevo_producto`).
   - Idioma (`es_AR` para Argentina).
   - Formato de variables: con nombre o posicionales.
   - Encabezado, cuerpo, ejemplos de cada variable, pie y botones si hacen falta.
5. Revisá el texto y hacé clic en **Enviar a revisión de Meta**.
6. Usá **Actualizar** para sincronizar el estado:
   - **En revisión**: esperar. No se puede enviar todavía.
   - **Aprobada**: ya aparece en el selector de plantillas de las conversaciones
     de WhatsApp de esa bandeja.
   - **Rechazada**: el motivo que devuelve Meta se muestra en la tarjeta de la
     plantilla.

## Cómo enviar una plantilla aprobada

1. Abrí una conversación de WhatsApp de la bandeja.
2. En el cuadro de respuesta, abrí el selector de **plantillas**.
3. Elegí la plantilla aprobada y, si tiene variables, completá los valores.
4. Enviá el mensaje.

Las plantillas aprobadas se pueden enviar aunque la ventana de 24 horas esté
cerrada. Las de Marketing se cobran y Meta puede limitar la entrega según la
interacción del contacto.

## Motivos frecuentes de rechazo

- Variables mal escritas, no consecutivas o al principio/final del cuerpo.
- Faltan los ejemplos de alguna variable.
- El texto no coincide con el idioma elegido.
- Pedidos de datos sensibles o contenido que no cumple las políticas de Meta.
- Demasiadas variables para el largo del texto.
- Plantilla duplicada.
- En Marketing, conviene incluir una forma clara de baja (por ejemplo en el pie o
  con un botón de respuesta rápida).

> Las plantillas con encabezado de imagen, video o documento todavía no se crean
> desde este formulario: se cargan directamente en Meta y después se actualiza la
> lista desde Thorque CRM.
