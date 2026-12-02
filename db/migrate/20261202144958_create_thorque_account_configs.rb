class CreateThorqueAccountConfigs < ActiveRecord::Migration[7.1]
  def change
    create_table :thorque_account_configs do |t|
      t.references :account, null: false, index: { unique: true }
      t.jsonb :config, null: false, default: {}
      t.text :meta_ads_token
      t.timestamps
    end
  end
end
