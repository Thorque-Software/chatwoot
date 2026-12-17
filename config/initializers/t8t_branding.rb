# T8T: evita que el reconciliador de plan de Chatwoot resetee el branding de Thorque CRM.
apply_guard = proc do
  service = 'Internal::ReconcilePlanConfigService'.safe_constantize
  service.prepend(T8t::BrandingReconcileGuard) if service && !(service < T8t::BrandingReconcileGuard)
end

Rails.application.config.to_prepare(&apply_guard)
Rails.application.config.after_initialize(&apply_guard)
