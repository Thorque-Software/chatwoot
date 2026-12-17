# Flags de T8t que necesita el frontend de cualquier usuario de la cuenta (ej. mostrar "Panel" en el menú).
class Api::V1::Accounts::T8t::FeaturesController < Api::V1::Accounts::BaseController
  def show
    setting = ::T8t::Setting.for(Current.account)
    render json: { timezone: setting.config['timezone'], agent_panel: setting.section(:agent_panel),
                   follow_up: { enabled: setting.feature_enabled?(:follow_up), send_hour: setting.follow_up_send_hour },
                   funnel_board: setting.section(:funnel_board).slice('enabled', 'abandon_hours', 'info_labels', 'inboxes'),
                   post_sale: { enabled: setting.feature_enabled?(:post_sale),
                                has_records: ::T8t::PostSalePurchase.exists?(account: Current.account) },
                   unread_tab: { enabled: setting.feature_enabled?(:unread_tab) },
                   new_message_notifications: setting.module_config(:new_message_notifications).slice('enabled', 'inbox_ids',
                                                                                                      'show_preview'),
                   marketing_templates: { enabled: setting.feature_enabled?(:marketing_templates) },
                   started_conversations: { enabled: setting.feature_enabled?(:started_conversations) },
                   send_contacts: { enabled: setting.feature_enabled?(:send_contacts) } }
  end
end
