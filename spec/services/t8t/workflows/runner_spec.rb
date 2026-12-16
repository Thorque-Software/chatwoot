require 'rails_helper'

RSpec.describe T8t::Workflows::Runner do
  let(:account) { create(:account) }
  let(:conversation) { create(:conversation, account: account) }
  let(:workflow) do
    T8t::Workflow.create!(
      account: account,
      name: 'Prueba',
      definition: {
        'nodes' => [
          { 'id' => 'trigger-1', 'type' => 'trigger.manual', 'config' => {} },
          { 'id' => 'condition-1', 'type' => 'action.condition',
            'config' => { 'field' => 'conversation.status', 'operator' => 'eq', 'value' => 'open' } },
          { 'id' => 'end-true', 'type' => 'action.end', 'config' => {} },
          { 'id' => 'end-false', 'type' => 'action.end', 'config' => {} }
        ],
        'edges' => [
          { 'id' => 'e1', 'source' => 'trigger-1', 'sourceHandle' => 'default', 'target' => 'condition-1' },
          { 'id' => 'e2', 'source' => 'condition-1', 'sourceHandle' => 'true', 'target' => 'end-true' },
          { 'id' => 'e3', 'source' => 'condition-1', 'sourceHandle' => 'false', 'target' => 'end-false' }
        ]
      }
    )
  end

  it 'runs a manual workflow and records each step' do
    run = workflow.runs.create!(account: account, status: 'pending', trigger_type: 'manual',
                                trigger_payload: { '__manual' => true, 'conversation_id' => conversation.id })

    described_class.new(run).perform

    expect(run.reload.status).to eq('completed')
    expect(run.steps.map(&:node_id)).to eq(%w[condition-1 end-true])
    expect(run.steps.first.output['result']).to be(true)
  end

  it 'runs the reception flow nodes' do
    seller = create(:user, account: account, role: :agent)
    other_seller = create(:user, account: account, role: :agent)
    contact = create(:contact, account: account, custom_attributes: {})
    pending_conversation = create(:conversation, account: account, contact: contact, status: 'pending')
    flow = T8t::Workflow.create!(
      account: account,
      name: 'Recepción',
      definition: {
        'nodes' => [
          { 'id' => 'trigger', 'type' => 'trigger.manual', 'config' => {} },
          { 'id' => 'label', 'type' => 'action.label_by_keywords',
            'config' => { 'text' => 'Quiero una bicicleta',
                          'rules' => [{ 'label' => 'bici', 'keywords' => ['bicicleta'] }].to_json } },
          { 'id' => 'hours', 'type' => 'action.business_hours',
            'config' => { 'schedule' => { 'days' => (0..6).to_a,
                                          'ranges' => [{ 'start' => '00:00', 'end' => '23:59' }] }.to_json } },
          { 'id' => 'assign', 'type' => 'action.assign_next_user',
            'config' => { 'sellers' => [{ 'id' => seller.id, 'presentation' => 'Hola, soy asesor.' },
                                        { 'id' => other_seller.id, 'presentation' => 'Hola, soy otra asesora.' }].to_json } },
          { 'id' => 'resolve', 'type' => 'action.change_status', 'config' => { 'status' => 'resolved' } },
          { 'id' => 'end', 'type' => 'action.end', 'config' => {} }
        ],
        'edges' => [
          { 'id' => 'e1', 'source' => 'trigger', 'sourceHandle' => 'default', 'target' => 'label' },
          { 'id' => 'e2', 'source' => 'label', 'sourceHandle' => 'default', 'target' => 'hours' },
          { 'id' => 'e3', 'source' => 'hours', 'sourceHandle' => 'true', 'target' => 'assign' },
          { 'id' => 'e4', 'source' => 'assign', 'sourceHandle' => 'default', 'target' => 'resolve' },
          { 'id' => 'e5', 'source' => 'resolve', 'sourceHandle' => 'default', 'target' => 'end' }
        ]
      }
    )
    run = flow.runs.create!(account: account, status: 'pending', trigger_type: 'manual',
                            trigger_payload: { '__manual' => true, 'conversation_id' => pending_conversation.id,
                                               'message_id' => nil })

    described_class.new(run).perform

    expect(run.reload.status).to eq('completed')
    expect(pending_conversation.reload.label_list).to include('bici')
    expect(pending_conversation.status).to eq('resolved')
    expect(pending_conversation.assignee_id).to eq(seller.id)
  end

  it 'dispatches matching triggers and enqueues a run' do
    workflow.update!(enabled: true, definition: workflow.definition.merge(
      'nodes' => [{ 'id' => 'trigger-1', 'type' => 'trigger.label_added', 'config' => { 'label' => 'seguimiento' } },
                  { 'id' => 'end', 'type' => 'action.end', 'config' => {} }],
      'edges' => [{ 'id' => 'e1', 'source' => 'trigger-1', 'sourceHandle' => 'default', 'target' => 'end' }]
    ))

    expect do
      T8t::Workflows::Dispatcher.new(account: account, event_type: 'label_added',
                                     payload: { 'conversation_id' => conversation.id, 'label' => 'seguimiento' }).perform
    end.to have_enqueued_job(T8t::Workflows::RunJob)
  end
end
