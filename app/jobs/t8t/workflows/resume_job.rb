class T8t::Workflows::ResumeJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform(run_id)
    run = T8t::WorkflowRun.find_by(id: run_id)
    return unless run && run.status == 'waiting'

    T8t::Workflows::Runner.new(run).perform
  end
end
