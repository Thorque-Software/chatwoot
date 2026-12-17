class AsyncDispatcher < BaseDispatcher
  def dispatch(event_name, timestamp, data)
    EventDispatcherJob.perform_later(event_name, timestamp, data)
  end

  def publish_event(event_name, timestamp, data)
    event_object = Events::Base.new(event_name, timestamp, data)
    publish(event_object.method_name, event_object)
  end

  def listeners
    [
      AutomationRuleListener.instance,
      CampaignListener.instance,
      CsatSurveyListener.instance,
      HookListener.instance,
      InstallationWebhookListener.instance,
      NotificationListener.instance,
      ParticipationListener.instance,
      Conversations::UnreadCounts::Listener.instance,
      ReportingEventListener.instance,
      WebhookListener.instance,
      T8t::AssignmentListener.instance, # T8T: asignaciones para el panel de vendedores
      T8t::PostSaleDeliveryListener.instance, # T8T: entrega real de postventa
      T8t::NewMessageNotificationListener.instance, # T8T: push de mensajes nuevos
      T8t::WorkflowListener.instance # T8T: workflows nativos
    ]
  end
end

AsyncDispatcher.prepend_mod_with('AsyncDispatcher')
