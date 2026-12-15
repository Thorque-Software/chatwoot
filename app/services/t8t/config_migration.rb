# Transforma la configuración vieja de T8t (secciones sueltas) a la forma
# nueva de T8t (labels + modules). Se usa en la migración de datos y en los
# tests de equivalencia.
class T8t::ConfigMigration
  LEGACY_LOST_LABEL = 'venta-perdida'.freeze

  def initialize(legacy_config)
    @legacy = (legacy_config || {}).deep_stringify_keys
  end

  def perform
    {
      'version' => T8t::AccountConfig::VERSION,
      'timezone' => timezone,
      'labels' => labels,
      'modules' => {
        'sales_panel' => sales_panel,
        'follow_ups' => follow_ups,
        'post_sale' => post_sale,
        'window_nudge' => window_nudge,
        'ads_attribution' => ads_attribution,
        'email_marketing' => email_marketing,
        'unread_tab' => module_defaults('unread_tab'),
        'new_message_notifications' => module_defaults('new_message_notifications'),
        'reception_bot' => module_defaults('reception_bot'),
        'marketing_templates' => module_defaults('marketing_templates'),
        'started_conversations' => module_defaults('started_conversations')
      }
    }
  end

  private

  def timezone
    @legacy['timezone'].presence || T8t::LegacyConfigDefaults::DEFAULTS['timezone']
  end

  def labels
    board = section('funnel_board')
    post_sale = section('post_sale')
    defaults = T8t::LegacyConfigDefaults::LABELS

    defaults.deep_dup.merge(
      'won' => post_sale['trigger_label'].presence || defaults['won'],
      'lost' => board['lost_label'].presence || defaults['lost'],
      'lost_legacy' => lost_legacy_labels(board),
      'repurchase' => board['repurchase_label'].presence || defaults['repurchase']
    )
  end

  def lost_legacy_labels(board)
    return [] if board['lost_label'].presence == LEGACY_LOST_LABEL

    [LEGACY_LOST_LABEL]
  end

  def sales_panel
    base = module_defaults('sales_panel')
    base.merge(agent_panel_values(section('agent_panel'), base))
        .merge(funnel_board_values(section('funnel_board'), base))
  end

  def agent_panel_values(agent, base)
    {
      'enabled' => value_or_default(agent['enabled'], base['enabled']),
      'agents_see_only_own' => value_or_default(agent['agents_see_only_own'], base['agents_see_only_own']),
      'hide_native_reports' => value_or_default(agent['hide_native_reports'], base['hide_native_reports']),
      'funnel_enabled' => value_or_default(agent['funnel_enabled'], base['funnel_enabled']),
      'seller_ids' => value_or_default(agent['seller_ids'], base['seller_ids']),
      'response_hours' => value_or_default(agent['response_hours'], base['response_hours']),
      'lookback_days' => value_or_default(agent['lookback_days'], base['lookback_days']),
      'legacy_balanced_assignment' => value_or_default(agent['balanced_assignment_enabled'], base['legacy_balanced_assignment'])
    }
  end

  def funnel_board_values(board, base)
    {
      'funnel_board_enabled' => value_or_default(board['enabled'], base['funnel_board_enabled']),
      'abandon_hours' => value_or_default(board['abandon_hours'], base['abandon_hours']),
      'info_labels' => value_or_default(board['info_labels'], base['info_labels']),
      'inboxes' => value_or_default(board['inboxes'], base['inboxes'])
    }
  end

  def follow_ups
    legacy = section('follow_up')
    base = module_defaults('follow_ups')

    base.merge(
      'enabled' => value_or_default(legacy['enabled'], base['enabled']),
      'aliases' => value_or_default(legacy['aliases'], base['aliases'])
    )
  end

  def post_sale
    legacy = section('post_sale')
    base = module_defaults('post_sale')

    base.merge(
      'enabled' => value_or_default(legacy['enabled'], base['enabled']),
      'send_hour_local' => value_or_default(legacy['send_hour_local'], base['send_hour_local']),
      'skip_sundays' => value_or_default(legacy['skip_sundays'], base['skip_sundays']),
      'delivery_timeout_hours' => value_or_default(legacy['delivery_timeout_hours'], base['delivery_timeout_hours']),
      'alert_user_ids' => value_or_default(legacy['alert_user_ids'], base['alert_user_ids']),
      'alert_email' => value_or_default(legacy['alert_email'], base['alert_email']),
      'stages' => migrated_stages(legacy['stages'], base['stages']),
      'rubros' => migrated_rubros
    )
  end

  def window_nudge
    legacy = section('funnel_board')['window_nudge'] || {}
    base = module_defaults('window_nudge')

    base.merge(
      'enabled' => value_or_default(legacy['enabled'], base['enabled']),
      'text' => value_or_default(legacy['text'], base['text']),
      'morning_time' => value_or_default(legacy['morning_time'], base['morning_time']),
      'evening_time' => value_or_default(legacy['evening_time'], base['evening_time']),
      'skip_sundays' => value_or_default(legacy['skip_sundays'], base['skip_sundays']),
      'margin_minutes' => value_or_default(legacy['margin_minutes'], base['margin_minutes']),
      'skip_labels' => value_or_default(legacy['skip_labels'], base['skip_labels'])
    )
  end

  def ads_attribution
    legacy = section('ads_attribution')
    base = module_defaults('ads_attribution')

    base.merge('enabled' => value_or_default(legacy['enabled'], base['enabled']))
  end

  def email_marketing
    legacy = section('email_marketing')
    base = module_defaults('email_marketing')

    base.merge(
      'enabled' => value_or_default(legacy['enabled'], base['enabled']),
      'max_per_hour' => value_or_default(legacy['max_per_hour'], base['max_per_hour']),
      'max_per_day' => value_or_default(legacy['max_per_day'], base['max_per_day']),
      'footer_html' => value_or_default(legacy['footer_html'], base['footer_html'])
    )
  end

  def migrated_stages(legacy_stages, default_stages)
    stages = default_stages.deep_dup
    (legacy_stages || {}).each do |key, stage|
      next unless stages.key?(key)

      stages[key]['days'] = value_or_default(stage['days'], stages[key]['days'])
      stages[key]['template'] = stage['template'].presence || stages[key]['template']
    end
    stages
  end

  # El rubro de T8t se deduce de estas etiquetas. Queda como configuración
  # del cliente para que el código deje de conocerlas.
  def migrated_rubros
    [
      {
        'label' => 'bici',
        'key' => 'bike',
        'product' => 'una bicicleta',
        'post_sale_product' => 'tu bicicleta'
      },
      {
        'label' => 'aparatosgim',
        'key' => 'gym',
        'product' => 'equipamiento de gimnasio',
        'post_sale_product' => 'tu equipo'
      }
    ]
  end

  def section(name)
    T8t::LegacyConfigDefaults::DEFAULTS.fetch(name, {}).deep_merge(@legacy[name] || {})
  end

  def module_defaults(key)
    defaults['modules'][key].deep_dup
  end

  def defaults
    T8t::AccountConfig::DEFAULTS
  end

  def value_or_default(value, default)
    value.nil? ? default : value
  end
end
