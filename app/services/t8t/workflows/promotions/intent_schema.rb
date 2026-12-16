class T8t::Workflows::Promotions::IntentSchema < RubyLLM::Schema
  boolean :asks_promotions,
          description: 'true si el cliente pide promociones, ofertas, descuentos o links de ofertas; false en cualquier otro caso'
  string :search_query,
         description: 'Término breve para buscar promociones publicadas (producto, marca o rubro). Vacío si pide promociones en general.'
end
