class RestoreThorqueBrandingConfig < ActiveRecord::Migration[7.1]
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
    'PRIVACY_URL' => 'https://thorque.com.ar/privacity.html',
    'LOGO' => '/brand-assets/logo.svg?v=thorque',
    'LOGO_DARK' => '/brand-assets/logo_dark.svg?v=thorque',
    'LOGO_THUMBNAIL' => '/brand-assets/logo_thumbnail.svg?v=thorque'
  }.freeze

  def up
    return unless table_exists?(:installation_configs)

    update_values(BRANDING_VALUES, 'Restoring Thorque CRM branding config')
    GlobalConfig.clear_cache
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

  def update_values(values, message)
    say_with_time message do
      values.each do |name, value|
        config = BrandingConfig.find_or_initialize_by(name: name)
        config.serialized_value = { value: value }.with_indifferent_access
        config.save!
      end
    end
  end
end
