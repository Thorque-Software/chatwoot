# Configuración por cuenta del portal T8t.
#
# El JSONB guarda la forma nueva (version + labels + modules). La forma vieja de
# T8t se obtiene con la fachada de compatibilidad en la siguiente fase.
class T8t::AccountConfig < ApplicationRecord
  include T8t::LegacyAccountConfigView
  include T8t::AccountLabels

  self.table_name = 't8t_account_configs'

  VERSION = 1

  MODULE_KEYS = %w[sales_panel follow_ups post_sale window_nudge ads_attribution email_marketing unread_tab
                   new_message_notifications reception_bot marketing_templates started_conversations].freeze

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
      },
      'reception_bot' => {
        'enabled' => false,
        'inbox_ids' => [],
        'debounce_seconds' => 8,
        'locality_timeout_minutes' => 30,
        'locality_attribute' => 'localidad',
        'schedule' => {
          'days' => [1, 2, 3, 4, 5, 6],
          'ranges' => [{ 'start' => '08:30', 'end' => '12:00' },
                       { 'start' => '16:30', 'end' => '20:30' }]
        },
        'messages' => {
          'greeting' => '¡Hola! Gracias por escribirnos.',
          'ask_locality' => '¿De qué localidad nos escribís?',
          'outside_hours_handoff' => 'Te derivamos al sector especializado.',
          'outside_hours_wait' => 'Un asesor va a retomar tu consulta cuando esté en el local.'
        },
        'promotions' => {
          'enabled' => false,
          'endpoint' => '',
          'general_url' => '',
          'max_results' => 3,
          'timeout_seconds' => 8,
          'ai_model' => '',
          'messages' => {
            'intro' => 'Estas son las promociones que encontré:',
            'empty' => 'Podés ver todas las promociones vigentes acá:'
          }
        },
        'sellers' => [],
        'rubros' => []
      },
      'marketing_templates' => { 'enabled' => false },
      'started_conversations' => {
        'enabled' => false,
        'inbox_ids' => [],
        'currency' => 'USD',
        'marketing_message_cost' => 0.0618,
        'utility_message_cost' => 0.026,
        'authentication_message_cost' => 0.026,
        'service_message_cost' => 0.026,
        'free_service_messages_per_month' => 1000
      }
    }
  }.freeze

  encrypts :meta_ads_token if Chatwoot.encryption_configured?

  belongs_to :account, inverse_of: :t8t_account_config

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
    merge_raw_config(T8t::LegacyConfigWriter.new(changes).perform)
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
