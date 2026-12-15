class T8t::WorkflowRun < ApplicationRecord
  self.table_name = 't8t_workflow_runs'

  STATUSES = %w[pending running waiting completed failed cancelled].freeze

  belongs_to :account
  belongs_to :workflow, class_name: 'T8t::Workflow', inverse_of: :runs
  has_many :steps, -> { order(:id) }, class_name: 'T8t::WorkflowRunStep', foreign_key: :workflow_run_id, dependent: :destroy

  validates :status, inclusion: { in: STATUSES }

  scope :recent, -> { order(created_at: :desc) }

  def finish!(status, error = nil)
    update!(status: status, error: error, finished_at: Time.current)
  end
end
