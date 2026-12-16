require 'rails_helper'

RSpec.describe T8t::Workflows::Templates do
  let(:account) { create(:account) }

  it 'builds a valid reception workflow from the template' do
    template = described_class.fetch('recepcion')
    workflow = account.t8t_workflows.create!(
      name: template[:name],
      description: template[:description],
      definition: template[:definition]
    )

    expect(workflow).to be_valid
    expect(workflow.nodes.map { |node| node['type'] }).to include(
      'trigger.message_created',
      'action.send_promotions',
      'action.business_hours',
      'action.assign_next_user'
    )
    expect(workflow.edges.all? { |edge| workflow.node(edge['source']) && workflow.node(edge['target']) }).to be(true)
  end
end
