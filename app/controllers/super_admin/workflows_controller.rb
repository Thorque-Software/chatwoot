class SuperAdmin::WorkflowsController < SuperAdmin::ApplicationController
  def index
    @accounts = Account.order(:name).includes(:t8t_workflows)
    workflows = @accounts.flat_map(&:t8t_workflows)
    @stats = {
      accounts: @accounts.size,
      flows: workflows.size,
      active: workflows.count(&:enabled?),
      paused: workflows.count { |workflow| !workflow.enabled? },
      runs: T8t::WorkflowRun.count
    }
  end
end
