require 'administrate/field/base'

# Muestra el rol del usuario en cada cuenta asociada (agente / administrador).
class UserAccountRolesField < Administrate::Field::Base
  def to_s
    data.to_s
  end
end
