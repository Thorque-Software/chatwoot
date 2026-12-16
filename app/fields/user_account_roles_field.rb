require 'administrate/field/base'

# Muestra el rol del usuario en cada cuenta asociada (agente / administrador).
class UserAccountRolesField < Administrate::Field::Base
  ROLE_LABELS = {
    'agent' => 'Agente',
    'administrator' => 'Administrador'
  }.freeze

  def to_s
    roles = memberships.map { |account_user| ROLE_LABELS[account_user.role.to_s] || account_user.role.to_s }
                       .uniq
    return roles.join(', ') if roles.present?
    return 'SuperAdmin' if resource.is_a?(SuperAdmin)

    '—'
  end

  private

  def memberships
    @memberships ||= resource.account_users.sort_by(&:account_id)
  end
end
