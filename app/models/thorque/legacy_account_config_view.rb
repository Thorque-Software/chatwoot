# Vista compatible con los servicios y controladores de Arroyo. Traduce la
# configuración nueva (modules + labels) a las secciones viejas. Se mantiene
# hasta el rename final del namespace.
module Thorque::LegacyAccountConfigView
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
    case name.to_sym
    when :agent_panel then module_enabled?(:sales_panel)
    when :funnel_board then module_config(:sales_panel)['funnel_board_enabled'] == true
    when :follow_up then module_enabled?(:follow_ups)
    when :post_sale then module_enabled?(:post_sale)
    when :ads_attribution then module_enabled?(:ads_attribution)
    when :email_marketing then module_enabled?(:email_marketing)
    else false
    end
  end

  # Hora local (0 a 23) en la que salen los seguimientos comerciales.
  def follow_up_send_hour
    hour = Integer(module_config(:follow_ups)['send_hour_local'], exception: false)
    hour&.between?(0, 23) ? hour : Thorque::AccountConfig::DEFAULTS.dig('modules', 'follow_ups', 'send_hour_local')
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
