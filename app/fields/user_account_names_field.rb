require 'administrate/field/base'

# Muestra las cuentas asociadas al usuario en el listado de Super Admin.
class UserAccountNamesField < Administrate::Field::Base
  def to_s
    names = memberships.filter_map { |account_user| account_user.account&.name }
    names.presence&.join(', ') || '—'
  end

  private

  def memberships
    @memberships ||= resource.account_users.sort_by(&:account_id)
  end
end
