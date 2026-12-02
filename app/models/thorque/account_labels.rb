# Helpers de etiquetas y rubros configurables por cuenta. Los servicios de
# Arroyo los usan en lugar de los strings fijos del cliente original.
module Thorque::AccountLabels
  def follow_up_label
    labels['follow_up']
  end

  def inactive_label
    labels['inactive']
  end

  def do_not_contact_label
    labels['do_not_contact']
  end

  def cancelled_label
    labels['cancelled']
  end

  def manual_follow_up_label
    labels['manual_follow_up']
  end

  # Etiquetas que bloquean los seguimientos comerciales (las mismas que usaba
  # Arroyo: no-contactar, venta-cancelada y la histórica venta-perdida).
  def send_exclusion_labels
    [do_not_contact_label, cancelled_label, *Array(labels['lost_legacy'])].compact.uniq
  end

  # Etiquetas que bloquean la postventa. La venta perdida no se excluye acá:
  # la postventa se dispara con la etiqueta de vendido.
  def post_sale_exclusion_labels
    [do_not_contact_label, cancelled_label].compact
  end

  def rubro_for(conversation_labels)
    configured = Array(module_config(:post_sale)['rubros']).find do |rubro|
      conversation_labels.include?(rubro['label'])
    end
    configured || generic_rubro
  end

  private

  def generic_rubro
    post_sale = module_config(:post_sale)
    {
      'key' => post_sale['default_rubro'].presence || 'generic',
      'product' => post_sale['generic_product'].presence || 'lo que estabas viendo',
      'post_sale_product' => post_sale['generic_post_sale_product'].presence || 'tu producto'
    }
  end
end
