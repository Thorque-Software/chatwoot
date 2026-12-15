class T8t::Workflows::RunJob < ApplicationJob
  queue_as :default

  def perform(run_id)
    run = T8t::WorkflowRun.find_by(id: run_id)
    return unless run
    return if %w[completed failed cancelled].include?(run.status)

    T8t::Workflows::Runner.new(run).perform
  end
end
