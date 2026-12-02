module Arroyo
  # Fachada temporal: el código de Arroyo sigue usando este nombre mientras
  # migramos al namespace Thorque. La configuración real vive en
  # thorque_account_configs.
  Setting = Thorque::AccountConfig
end
