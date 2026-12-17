# T8T: el reconciliador de plan de Chatwoot (community) restablece una vez por día
# las claves de branding a los valores por defecto de Chatwoot. En este fork el
# branding es Thorque CRM, así que esas claves nunca se pisan desde el reconciliador.
module T8t::BrandingReconcileGuard
  PRESERVED_KEYS = %w[
    INSTALLATION_NAME
    BRAND_NAME
    BRAND_URL
    WIDGET_BRAND_URL
    TERMS_URL
    PRIVACY_URL
    LOGO
    LOGO_DARK
    LOGO_THUMBNAIL
  ].freeze

  private

  def premium_config
    super.reject do |config|
      PRESERVED_KEYS.include?(config.with_indifferent_access[:name])
    end
  end
end
