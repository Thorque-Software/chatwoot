# Registro de módulos del portal. Es la fuente de verdad de qué se puede
# prender por cuenta y qué metadatos consume el panel de Super Admin.
module Thorque::Modules
  Definition = Struct.new(:key, :name_key, :description_key, :channels, :depends_on, keyword_init: true) do
    def name
      I18n.t(name_key, default: key.humanize)
    end

    def description
      I18n.t(description_key, default: '')
    end
  end

  DEFINITIONS = {
    'sales_panel' => Definition.new(
      key: 'sales_panel',
      name_key: 'thorque.modules.sales_panel.name',
      description_key: 'thorque.modules.sales_panel.description',
      channels: %w[whatsapp instagram],
      depends_on: []
    ),
    'follow_ups' => Definition.new(
      key: 'follow_ups',
      name_key: 'thorque.modules.follow_ups.name',
      description_key: 'thorque.modules.follow_ups.description',
      channels: %w[whatsapp],
      depends_on: []
    ),
    'post_sale' => Definition.new(
      key: 'post_sale',
      name_key: 'thorque.modules.post_sale.name',
      description_key: 'thorque.modules.post_sale.description',
      channels: %w[whatsapp],
      depends_on: []
    ),
    'window_nudge' => Definition.new(
      key: 'window_nudge',
      name_key: 'thorque.modules.window_nudge.name',
      description_key: 'thorque.modules.window_nudge.description',
      channels: %w[whatsapp],
      depends_on: []
    ),
    'ads_attribution' => Definition.new(
      key: 'ads_attribution',
      name_key: 'thorque.modules.ads_attribution.name',
      description_key: 'thorque.modules.ads_attribution.description',
      channels: %w[whatsapp],
      depends_on: []
    ),
    'email_marketing' => Definition.new(
      key: 'email_marketing',
      name_key: 'thorque.modules.email_marketing.name',
      description_key: 'thorque.modules.email_marketing.description',
      channels: %w[email],
      depends_on: []
    ),
    'unread_tab' => Definition.new(
      key: 'unread_tab',
      name_key: 'thorque.modules.unread_tab.name',
      description_key: 'thorque.modules.unread_tab.description',
      channels: %w[whatsapp instagram email],
      depends_on: []
    ),
    'new_message_notifications' => Definition.new(
      key: 'new_message_notifications',
      name_key: 'thorque.modules.new_message_notifications.name',
      description_key: 'thorque.modules.new_message_notifications.description',
      channels: %w[whatsapp instagram email],
      depends_on: []
    )
  }.freeze

  def self.all
    DEFINITIONS.values
  end

  def self.fetch(key)
    DEFINITIONS.fetch(key.to_s)
  end

  def self.registered?(key)
    DEFINITIONS.key?(key.to_s)
  end
end
