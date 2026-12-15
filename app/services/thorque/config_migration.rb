# Compatibility shim for the existing backfill migration, which was written
# before the rename to t8t. New code must use T8t::ConfigMigration.
module Thorque
  ConfigMigration = T8t::ConfigMigration
end
