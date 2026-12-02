class BackfillThorqueAccountConfigs < ActiveRecord::Migration[7.1]
  class MigrationArroyoSetting < ActiveRecord::Base
    self.table_name = 'arroyo_settings'

    encrypts :meta_ads_token if Chatwoot.encryption_configured?
  end

  class MigrationThorqueAccountConfig < ActiveRecord::Base
    self.table_name = 'thorque_account_configs'

    encrypts :meta_ads_token if Chatwoot.encryption_configured?
  end

  def up
    MigrationArroyoSetting.find_each do |legacy|
      target = MigrationThorqueAccountConfig.find_or_initialize_by(account_id: legacy.account_id)
      target.config = Thorque::ConfigMigration.new(legacy.config).perform
      target.meta_ads_token = legacy.meta_ads_token
      target.save!
    end
  end

  def down
    MigrationThorqueAccountConfig.delete_all
  end
end
