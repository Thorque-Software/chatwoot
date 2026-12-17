# Vista compatible con los servicios y controladores de T8t. Traduce la
# configuración nueva (modules + labels) a las secciones viejas. Se mantiene
# hasta el rename final del namespace.
module T8t::LegacyAccountConfigView
  FEATURE_MODULES = {
    agent_panel: :sales_panel,
    follow_up: :follow_ups,
    post_sale: :post_sale,
    ads_attribution: :ads_attribution,
    email_marketing: :email_marketing,
    unread_tab: :unread_tab,
    new_message_notifications: :new_message_notifications,
    marketing_templates: :marketing_templates,
    started_conversations: :started_conversations,
    send_contacts: :send_contacts
  }.freeze

  def legacy_config
    @legacy_config ||= {
      'timezone' => timezone,
      'agent_panel' => legacy_sales_panel,
      'follow_up' => module_config(:follow_ups),
      'post_sale' => module_config(:post_sale).merge('trigger_label' => labels['won']),
      'funnel_board' => legacy_funnel_board,
      'ads_attribution' => module_config(:ads_attribution),
      'email_marketing' => module_config(:email_marketing)
    }
  end

  def section(name)
    legacy_config[name.to_s]
  end

  def feature_enabled?(name)
    key = name.to_sym
    return module_config(:sales_panel)['funnel_board_enabled'] == true if key == :funnel_board

    module_key = FEATURE_MODULES[key]
    module_key ? module_enabled?(module_key) : false
  end

  # Hora local (0 a 23) en la que salen los seguimientos comerciales.
  def follow_up_send_hour
    hour = Integer(module_config(:follow_ups)['send_hour_local'], exception: false)
    hour&.between?(0, 23) ? hour : T8t::AccountConfig::DEFAULTS.dig('modules', 'follow_ups', 'send_hour_local')
  end

  def follow_up_signature(name)
    match = section(:follow_up)['aliases'].find { |item| item['name'].strip.casecmp?(name.to_s.strip) }
    match ? match['alias'].strip : name
  end

  def label_outcome(added)
    return 'won' if added.include?(labels['won'])

    'lost' if added.intersect?(lost_labels)
  end

  def lost_labels
    result = Array(labels['lost_legacy']).dup
    result << labels['lost'] if module_config(:sales_panel)['funnel_board_enabled']
    result.compact.uniq
  end

  private

  def legacy_sales_panel
    panel = module_config(:sales_panel)
    {
      'enabled' => panel['enabled'],
      'agents_see_only_own' => panel['agents_see_only_own'],
      'hide_native_reports' => panel['hide_native_reports'],
      'funnel_enabled' => panel['funnel_enabled'],
      'balanced_assignment_enabled' => panel['legacy_balanced_assignment'],
      'seller_ids' => panel['seller_ids'],
      'response_hours' => panel['response_hours'],
      'lookback_days' => panel['lookback_days']
    }
  end

  def legacy_funnel_board
    panel = module_config(:sales_panel)
    {
      'enabled' => panel['funnel_board_enabled'],
      'abandon_hours' => panel['abandon_hours'],
      'lost_label' => labels['lost'],
      'repurchase_label' => labels['repurchase'],
      'info_labels' => panel['info_labels'],
      'inboxes' => panel['inboxes'],
      'window_nudge' => module_config(:window_nudge)
    }
  end
end
