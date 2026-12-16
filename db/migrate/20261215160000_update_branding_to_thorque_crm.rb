class UpdateBrandingToThorqueCrm < ActiveRecord::Migration[7.1]
  class BrandingConfig < ActiveRecord::Base
    self.table_name = 'installation_configs'
    serialize :serialized_value, coder: YAML, type: ActiveSupport::HashWithIndifferentAccess, default: {}.with_indifferent_access
  end

  BRANDING_VALUES = {
    'INSTALLATION_NAME' => 'Thorque CRM',
    'BRAND_NAME' => 'Thorque CRM',
    'BRAND_URL' => 'https://thorque.com.ar',
    'WIDGET_BRAND_URL' => 'https://thorque.com.ar',
    'TERMS_URL' => 'https://thorque.com.ar',
    'PRIVACY_URL' => 'https://thorque.com.ar/privacity.html'
  }.freeze

  REVERT_VALUES = {
    'INSTALLATION_NAME' => 't8t',
    'BRAND_NAME' => 't8t',
    'BRAND_URL' => 'https://www.chatwoot.com',
    'WIDGET_BRAND_URL' => 'https://www.chatwoot.com',
    'TERMS_URL' => 'https://www.chatwoot.com/terms-of-service',
    'PRIVACY_URL' => 'https://www.chatwoot.com/privacy-policy'
  }.freeze

  def up
    return unless table_exists?(:installation_configs)

    update_values(BRANDING_VALUES, 'Updating branding to Thorque CRM')
    GlobalConfig.clear_cache
  end

  def down
    return unless table_exists?(:installation_configs)

    update_values(REVERT_VALUES, 'Reverting branding values')
    GlobalConfig.clear_cache
  end

  private

  def update_values(values, message)
    say_with_time message do
      values.each do |name, value|
        BrandingConfig.where(name: name).find_each do |config|
          config.update!(serialized_value: { value: value }.with_indifferent_access, updated_at: Time.current)
        end
      end
    end
  end
end
