require 'rails_helper'

RSpec.describe T8t::Workflow do
  let(:account) { create(:account) }

  it 'normalizes the definition and bumps the version when it changes' do
    workflow = described_class.create!(
      account: account,
      name: 'Recepción',
      definition: {
        nodes: [{ id: 'trigger-1', type: 'trigger.manual', position: { x: 10, y: 20 } }],
        edges: []
      }
    )

    expect(workflow.definition['nodes'].first).to include('id' => 'trigger-1', 'config' => {})
    expect(workflow.version).to eq(1)

    workflow.update!(definition: workflow.definition.merge('edges' => []))
    expect(workflow.reload.version).to eq(1)

    workflow.update!(definition: {
                      'nodes' => [
                        { 'id' => 'trigger-1', 'type' => 'trigger.manual' },
                        { 'id' => 'end-1', 'type' => 'action.end' }
                      ],
                      'edges' => [{ 'id' => 'edge-1', 'source' => 'trigger-1', 'target' => 'end-1' }]
                    })
    expect(workflow.reload.version).to eq(2)
  end

  it 'rejects edges pointing to unknown nodes' do
    workflow = described_class.new(
      account: account,
      name: 'Inválido',
      definition: {
        'nodes' => [{ 'id' => 'trigger-1', 'type' => 'trigger.manual' }],
        'edges' => [{ 'id' => 'edge-1', 'source' => 'trigger-1', 'target' => 'missing' }]
      }
    )

    expect(workflow).not_to be_valid
    expect(workflow.errors[:definition]).to include('edges must point to existing nodes')
  end
end
