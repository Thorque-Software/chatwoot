require 'administrate/field/base'

# Muestra las cuentas asociadas al usuario en el listado de Super Admin.
class UserAccountNamesField < Administrate::Field::Base
  def to_s
    data.to_s
  end
end
