class T8t::WorkflowRunStep < ApplicationRecord
  self.table_name = 't8t_workflow_run_steps'

  belongs_to :workflow_run, class_name: 'T8t::WorkflowRun', foreign_key: :workflow_run_id

  validates :node_id, :node_type, :status, presence: true
end
