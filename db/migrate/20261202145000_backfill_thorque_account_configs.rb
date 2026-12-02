class BackfillThorqueAccountConfigs < ActiveRecord::Migration[7.1]
  def up
    legacy_settings.find_each do |legacy|
      target = account_configs.find_or_initialize_by(account_id: legacy.account_id)
      target.config = Thorque::ConfigMigration.new(legacy.config).perform
      target.meta_ads_token = legacy.meta_ads_token
      target.save!
    end
  end

  def down
    account_configs.delete_all
  end

  private

  def legacy_settings
    @legacy_settings ||= Class.new(ActiveRecord::Base) do
      self.table_name = 'arroyo_settings'

      encrypts :meta_ads_token if Chatwoot.encryption_configured?
    end
  end

  def account_configs
    @account_configs ||= Class.new(ActiveRecord::Base) do
      self.table_name = 'thorque_account_configs'

      encrypts :meta_ads_token if Chatwoot.encryption_configured?
    end
  end
end
