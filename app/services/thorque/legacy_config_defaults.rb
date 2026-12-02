# Snapshot de los defaults de Arroyo::Setting al momento de la migración.
# Se congela acá para que el backfill no dependa de que el modelo viejo siga
# existiendo ni de los defaults nuevos de Thorque.
module Thorque::LegacyConfigDefaults
  LABELS = {
    'won' => 'vendido',
    'lost' => 'noquierenada',
    'follow_up' => 'seguimiento',
    'do_not_contact' => 'no-contactar',
    'cancelled' => 'venta-cancelada',
    'manual_follow_up' => 'seguimiento-manual',
    'repurchase' => 'recompra',
    'inactive' => 'inactivo'
  }.freeze

  DEFAULTS = {
    'timezone' => 'America/Argentina/Buenos_Aires',
    'agent_panel' => {
      'enabled' => false,
      'agents_see_only_own' => true,
      'hide_native_reports' => false,
      'funnel_enabled' => false,
      'balanced_assignment_enabled' => false,
      'seller_ids' => [],
      'response_hours' => 4,
      'lookback_days' => 7
    },
    'follow_up' => {
      'enabled' => false,
      'aliases' => [
        { 'name' => 'Julieta Peralta', 'alias' => 'Juli' },
        { 'name' => 'Marcos Peralta', 'alias' => 'Marcos' }
      ]
    },
    'post_sale' => {
      'enabled' => false,
      'trigger_label' => 'vendido',
      'send_hour_local' => 10,
      'skip_sundays' => false,
      'stages' => {
        'd1' => { 'days' => 1, 'template' => 'postventa_d1' },
        'd7' => { 'days' => 7, 'template' => 'postventa_d7' },
        'd30' => { 'days' => 30, 'template' => 'postventa_d30' }
      },
      'delivery_timeout_hours' => 6,
      'alert_user_ids' => [],
      'alert_email' => false
    },
    'funnel_board' => {
      'enabled' => false,
      'abandon_hours' => 24,
      'lost_label' => 'noquierenada',
      'repurchase_label' => 'recompra',
      'info_labels' => [
        { 'label' => 'cotizado', 'enabled' => true },
        { 'label' => 'cuota', 'enabled' => true },
        { 'label' => 'turnotaller', 'enabled' => true }
      ],
      'inboxes' => [],
      'window_nudge' => {
        'enabled' => false,
        'text' => 'Hola {{contact.first_name}}, ¿pudiste ver lo que te pasamos? Si querés seguimos por acá 😊',
        'morning_time' => '08:30',
        'evening_time' => '19:00',
        'skip_sundays' => true,
        'margin_minutes' => 30,
        'skip_labels' => ['seguimiento']
      }
    },
    'ads_attribution' => { 'enabled' => false },
    'email_marketing' => {
      'enabled' => false,
      'max_per_hour' => 100,
      'max_per_day' => 400,
      'footer_html' => ''
    }
  }.freeze
end
