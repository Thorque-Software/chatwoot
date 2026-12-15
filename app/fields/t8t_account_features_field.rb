require 'administrate/field/base'

# T8T: muestra las features nativas de Chatwoot y los módulos T8t en la misma grilla.
class T8tAccountFeaturesField < Administrate::Field::Base
  def to_s
    data
  end

  def t8t_modules
    @t8t_modules ||= begin
      config = ::T8t::AccountConfig.for(resource)
      ::T8t::Modules.all.map do |mod|
        {
          key: mod.key,
          name: mod.name,
          description: mod.description,
          enabled: config.module_enabled?(mod.key)
        }
      end
    end
  end
end
