class SyncDispatcher < BaseDispatcher
  def dispatch(event_name, timestamp, data)
    event_object = Events::Base.new(event_name, timestamp, data)
    publish(event_object.method_name, event_object)
  end

  def listeners
    [ActionCableListener.instance, AgentBotListener.instance,
     T8t::CommercialListener.instance, # T8T: actor/origen comercial antes de los procesos asíncronos
     T8t::PostSaleListener.instance] # T8T: fecha y vendedor al registrar vendido
  end
end
