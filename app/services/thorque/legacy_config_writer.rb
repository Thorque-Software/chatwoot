# Traduce los cambios con la forma vieja de Arroyo a la forma nueva de Thorque.
# Es una capa de compatibilidad para los servicios y specs que todavía escriben
# secciones sueltas; se elimina cuando termine el rename.
class Thorque::LegacyConfigWriter
  def initialize(changes)
    @changes = changes.to_h.deep_stringify_keys
  end

  def perform
    result = {}
    add(result, 'timezone', @changes['timezone'])
    add_module(result, 'sales_panel', sales_panel_changes)
    add_module(result, 'follow_ups', @changes['follow_up'])
    add_module(result, 'post_sale', post_sale_changes)
    add_module(result, 'window_nudge', @changes.dig('funnel_board', 'window_nudge'))
    add_module(result, 'ads_attribution', @changes['ads_attribution'])
    add_module(result, 'email_marketing', @changes['email_marketing'])
    add_labels(result, labels_changes)
    result
  end

  private

  def sales_panel_changes
    panel = (@changes['agent_panel'] || {}).deep_dup
    panel['legacy_balanced_assignment'] = panel.delete('balanced_assignment_enabled') if panel.key?('balanced_assignment_enabled')

    board = @changes['funnel_board'] || {}
    panel['funnel_board_enabled'] = board['enabled'] if board.key?('enabled')
    %w[abandon_hours info_labels inboxes].each do |key|
      panel[key] = board[key] if board.key?(key)
    end
    panel
  end

  def post_sale_changes
    post_sale = (@changes['post_sale'] || {}).deep_dup
    post_sale.delete('trigger_label')
    post_sale
  end

  def labels_changes
    labels = {}
    board = @changes['funnel_board'] || {}
    labels['lost'] = board['lost_label'] if board.key?('lost_label')
    labels['repurchase'] = board['repurchase_label'] if board.key?('repurchase_label')

    won = @changes.dig('post_sale', 'trigger_label')
    labels['won'] = won if won.present?
    labels
  end

  def add(result, key, value)
    result[key] = value unless value.nil?
  end

  def add_module(result, key, value)
    return if value.blank?

    result['modules'] ||= {}
    result['modules'][key] = value
  end

  def add_labels(result, labels)
    return if labels.blank?

    result['labels'] = labels
  end
end
