class VersionBrandingLogoAssets < ActiveRecord::Migration[7.1]
  class BrandingConfig < ActiveRecord::Base
    self.table_name = 'installation_configs'
    serialize :serialized_value, coder: YAML, type: ActiveSupport::HashWithIndifferentAccess, default: {}.with_indifferent_access
  end

  VERSIONED_VALUES = {
    'LOGO' => '/brand-assets/logo.svg?v=thorque',
    'LOGO_DARK' => '/brand-assets/logo_dark.svg?v=thorque',
    'LOGO_THUMBNAIL' => '/brand-assets/logo_thumbnail.svg?v=thorque'
  }.freeze

  ORIGINAL_VALUES = {
    'LOGO' => '/brand-assets/logo.svg',
    'LOGO_DARK' => '/brand-assets/logo_dark.svg',
    'LOGO_THUMBNAIL' => '/brand-assets/logo_thumbnail.svg'
  }.freeze

  def up
    return unless table_exists?(:installation_configs)

    update_values(VERSIONED_VALUES, 'Versioning branding logo assets')
    GlobalConfig.clear_cache
  end

  def down
    return unless table_exists?(:installation_configs)

    update_values(ORIGINAL_VALUES, 'Reverting branding logo asset versions')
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
