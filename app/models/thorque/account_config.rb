# Configuración por cuenta del portal Thorque.
#
# El JSONB guarda la forma nueva (version + labels + modules). La forma vieja de
# Arroyo se obtiene con la fachada de compatibilidad en la siguiente fase.
class Thorque::AccountConfig < ApplicationRecord
  include Thorque::LegacyAccountConfigView
  include Thorque::AccountLabels

  self.table_name = 'thorque_account_configs'

  VERSION = 1

  MODULE_KEYS = %w[
    sales_panel
    follow_ups
    post_sale
    window_nudge
    ads_attribution
    email_marketing
    unread_tab
    new_message_notifications
  ].freeze

  STAGES = %w[d1 d7 d30].freeze

  DEFAULTS = {
    'version' => VERSION,
    'timezone' => 'America/Argentina/Buenos_Aires',
    'labels' => {
      'won' => 'vendido',
      'lost' => 'no-interesado',
      'lost_legacy' => ['venta-perdida'],
      'follow_up' => 'seguimiento',
      'do_not_contact' => 'no-contactar',
      'cancelled' => 'venta-cancelada',
      'manual_follow_up' => 'seguimiento-manual',
      'repurchase' => 'recompra',
      'inactive' => 'inactivo'
    },
    'modules' => {
      'sales_panel' => {
        'enabled' => false,
        'agents_see_only_own' => true,
        'hide_native_reports' => false,
        'funnel_enabled' => false,
        'funnel_board_enabled' => false,
        'abandon_hours' => 24,
        'info_labels' => [
          { 'label' => 'cotizado', 'enabled' => true },
          { 'label' => 'cuota', 'enabled' => true },
          { 'label' => 'turnotaller', 'enabled' => true }
        ],
        'inboxes' => [],
        'seller_ids' => [],
        'response_hours' => 4,
        'lookback_days' => 7,
        'legacy_balanced_assignment' => false
      },
      'follow_ups' => {
        'enabled' => false,
        'send_hour_local' => 10,
        'aliases' => []
      },
      'post_sale' => {
        'enabled' => false,
        'send_hour_local' => 10,
        'skip_sundays' => false,
        'stages' => {
          'd1' => { 'days' => 1, 'template' => nil },
          'd7' => { 'days' => 7, 'template' => nil },
          'd30' => { 'days' => 30, 'template' => nil }
        },
        'rubros' => [],
        'default_rubro' => 'generic',
        'generic_product' => 'lo que estabas viendo',
        'generic_post_sale_product' => 'tu producto',
        'delivery_timeout_hours' => 6,
        'alert_user_ids' => [],
        'alert_email' => false
      },
      'window_nudge' => {
        'enabled' => false,
        'text' => 'Hola {{contact.first_name}}, ¿pudiste ver lo que te pasamos? Si querés seguimos por acá.',
        'morning_time' => '08:30',
        'evening_time' => '19:00',
        'skip_sundays' => true,
        'margin_minutes' => 30,
        'skip_labels' => ['seguimiento']
      },
      'ads_attribution' => {
        'enabled' => false
      },
      'email_marketing' => {
        'enabled' => false,
        'max_per_hour' => 100,
        'max_per_day' => 400,
        'footer_html' => ''
      },
      'unread_tab' => {
        'enabled' => false
      },
      'new_message_notifications' => {
        'enabled' => false,
        'inbox_ids' => [],
        'show_preview' => true
      }
    }
  }.freeze

  encrypts :meta_ads_token if Chatwoot.encryption_configured?

  belongs_to :account, inverse_of: :thorque_account_config

  validates :account_id, uniqueness: true
  after_save :clear_config_caches

  scope :with_follow_ups_enabled, -> { where("config #>> '{modules,follow_ups,enabled}' = 'true'") }
  scope :with_window_nudge_enabled, -> { where("config #>> '{modules,window_nudge,enabled}' = 'true'") }

  def self.for(account)
    find_or_initialize_by(account: account)
  end

  # Configuración con defaults aplicados. Es la forma nueva que consume el panel.
  def config
    @config ||= DEFAULTS.deep_dup.deep_merge(self[:config] || {})
  end

  def module_config(key)
    config.dig('modules', key.to_s) || {}
  end

  def module_enabled?(key)
    module_config(key)['enabled'] == true
  end

  def labels
    config['labels']
  end

  def timezone
    config['timezone']
  end

  def update_module(key, changes)
    key = key.to_s
    raise KeyError, "unknown module #{key}" unless MODULE_KEYS.include?(key)

    merge_raw_config('modules' => { key => changes })
  end

  def merge_config(changes)
    merge_raw_config(Thorque::LegacyConfigWriter.new(changes).perform)
  end

  def merge_raw_config(changes)
    self[:config] = (self[:config] || {}).deep_merge(changes.to_h.deep_stringify_keys)
    clear_config_caches
    self
  end

  private

  def clear_config_caches
    @config = nil
    @legacy_config = nil
  end
end
