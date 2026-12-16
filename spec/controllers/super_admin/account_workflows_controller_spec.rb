require 'rails_helper'

RSpec.describe 'Super Admin account workflows', type: :request do
  let!(:super_admin) { create(:super_admin) }
  let!(:account) { create(:account) }

  before { sign_in(super_admin, scope: :super_admin) }

  it 'lists workflows of the account' do
    account.t8t_workflows.create!(name: 'Recepción', definition: { nodes: [], edges: [] })

    get "/super_admin/accounts/#{account.id}/workflows"

    expect(response).to have_http_status(:success)
    expect(response.body).to include('Recepción')
  end

  it 'installs the reception template as an editable workflow' do
    agent = create(:user, account: account, role: :agent, name: 'Julieta Pérez')
    post "/super_admin/accounts/#{account.id}/workflows/install_template", params: { template_key: 'recepcion' }

    workflow = account.t8t_workflows.find_by!(name: 'Bot de recepción')
    expect(response).to redirect_to(edit_super_admin_account_workflow_path(account, workflow))
    expect(workflow).not_to be_enabled
    expect(workflow.nodes.map { |node| node['type'] }).to include(
      'trigger.message_created', 'action.send_promotions', 'action.business_hours', 'action.assign_next_user'
    )
    assign_node = workflow.nodes.find { |node| node['type'] == 'action.assign_next_user' }
    expect(JSON.parse(assign_node.dig('config', 'sellers')).first).to include(
      'id' => agent.id, 'presentation' => 'Hola, soy Julieta. ¿En qué te ayudo?'
    )
  end

  it 'lists accounts and workflows in the global super admin flows section' do
    workflow = account.t8t_workflows.create!(name: 'Recepción', definition: { nodes: [], edges: [] })

    get '/super_admin/workflows'

    expect(response).to have_http_status(:success)
    expect(response.body).to include(account.name, workflow.name)
  end

  it 'renders the runs list and detail pages' do
    workflow = account.t8t_workflows.create!(
      name: 'Recepción',
      definition: {
        'nodes' => [{ 'id' => 'end', 'type' => 'action.end', 'config' => {} }],
        'edges' => []
      }
    )
    run = workflow.runs.create!(account: account, status: 'completed', trigger_type: 'manual',
                                trigger_payload: {}, started_at: Time.current, finished_at: Time.current)
    run.steps.create!(node_id: 'end', node_type: 'action.end', status: 'completed', output: { 'ok' => true })

    get "/super_admin/accounts/#{account.id}/workflows/#{workflow.id}/runs"
    expect(response).to have_http_status(:success)
    expect(response.body).to include("##{run.id}")

    get "/super_admin/accounts/#{account.id}/workflows/#{workflow.id}/runs/#{run.id}"
    expect(response).to have_http_status(:success)
    expect(response.body).to include('action.end')
  end

  it 'creates and updates a workflow through JSON' do
    post "/super_admin/accounts/#{account.id}/workflows", as: :json, params: {
      name: 'Nuevo',
      description: 'Prueba',
      definition: { nodes: [{ id: 'trigger-1', type: 'trigger.manual', config: {} }], edges: [] }
    }

    expect(response).to have_http_status(:created)
    workflow = account.t8t_workflows.find_by!(name: 'Nuevo')

    patch "/super_admin/accounts/#{account.id}/workflows/#{workflow.id}", as: :json, params: {
      name: 'Actualizado',
      enabled: true,
      definition: workflow.definition
    }

    expect(response).to have_http_status(:success)
    expect(workflow.reload).to have_attributes(name: 'Actualizado', enabled: true)
  end

  it 'tests a manual workflow and records the run' do
    workflow = account.t8t_workflows.create!(
      name: 'Manual',
      definition: {
        'nodes' => [{ 'id' => 'trigger-1', 'type' => 'trigger.manual', 'config' => {} },
                    { 'id' => 'end', 'type' => 'action.end', 'config' => {} }],
        'edges' => [{ 'id' => 'e1', 'source' => 'trigger-1', 'sourceHandle' => 'default', 'target' => 'end' }]
      }
    )

    post "/super_admin/accounts/#{account.id}/workflows/#{workflow.id}/test", as: :json, params: { payload: {} }

    expect(response).to have_http_status(:success)
    expect(workflow.runs.last.status).to eq('completed')
  end
end
