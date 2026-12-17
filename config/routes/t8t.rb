# Rutas del fork T8t. Se cargan con `draw :t8t` dentro del scope de cuenta
# en config/routes.rb: /api/v1/accounts/:account_id/t8t/...
namespace :t8t do
  scope :contact_messages, controller: 'contact_messages' do
    get 'contacts', action: :contacts
    post '/', action: :create
  end
  scope :commercial, controller: 'commercial' do
    get 'report', action: :report
    get 'opportunities', action: :opportunities
    post 'opportunities', action: :create
    patch 'opportunities/:id', action: :update
    get 'export', action: :export
    get 'contexts', action: :contexts
    post 'assign', action: :assign
    post 'follow_up/message', action: :follow_up_message
    post 'follow_up/complete', action: :complete_follow_up
  end
  scope 'commercial/board', controller: 'board' do
    get '/', action: :show
    get 'opportunities', action: :opportunities
    get 'export', action: :export
  end
  scope 'commercial/follow_ups', controller: 'follow_ups' do
    get '/', action: :index
    post 'send_now', action: :send_now
    patch 'reschedule', action: :reschedule
    post 'enroll', action: :enroll
  end
  scope :post_sale, controller: 'post_sale' do
    get 'purchases', action: :purchases
    put 'purchases/:reference/plan', action: :plan
    patch 'purchases/:reference', action: :correct_date
    get 'follow_ups', action: :index
    post 'follow_ups/:id/message', action: :create_message
    post 'follow_ups/:id/resolve', action: :resolve
    post 'conversations/:conversation_id/attributes', action: :merge_attributes
  end
  scope :marketing_templates, controller: 'marketing_templates' do
    get '/', action: :index
    post '/', action: :create
    post 'sync', action: :sync
  end
  scope :started_conversations, controller: 'started_conversations' do
    get '/', action: :show
  end
  resource :features, only: [:show]
  resource :agent_panel, only: [:show], controller: 'agent_panel' do
    get :conversations
    get :windows
    get :export
  end
end

# T8T: alias temporal para los endpoints viejos /arroyo mientras se termina de migrar n8n.
namespace :arroyo, module: 't8t' do
  scope :commercial, controller: 'commercial' do
    get 'report', action: :report
    get 'opportunities', action: :opportunities
    post 'opportunities', action: :create
    patch 'opportunities/:id', action: :update
    get 'export', action: :export
    get 'contexts', action: :contexts
    post 'assign', action: :assign
    post 'follow_up/message', action: :follow_up_message
    post 'follow_up/complete', action: :complete_follow_up
  end
  scope 'commercial/board', controller: 'board' do
    get '/', action: :show
    get 'opportunities', action: :opportunities
    get 'export', action: :export
  end
  scope 'commercial/follow_ups', controller: 'follow_ups' do
    get '/', action: :index
    post 'send_now', action: :send_now
    patch 'reschedule', action: :reschedule
    post 'enroll', action: :enroll
  end
  scope :post_sale, controller: 'post_sale' do
    get 'purchases', action: :purchases
    put 'purchases/:reference/plan', action: :plan
    patch 'purchases/:reference', action: :correct_date
    get 'follow_ups', action: :index
    post 'follow_ups/:id/message', action: :create_message
    post 'follow_ups/:id/resolve', action: :resolve
    post 'conversations/:conversation_id/attributes', action: :merge_attributes
  end
  scope :marketing_templates, controller: 'marketing_templates' do
    get '/', action: :index
    post '/', action: :create
    post 'sync', action: :sync
  end
  scope :started_conversations, controller: 'started_conversations' do
    get '/', action: :show
  end
  resource :features, only: [:show]
  resource :agent_panel, only: [:show], controller: 'agent_panel' do
    get :conversations
    get :windows
    get :export
  end
end
