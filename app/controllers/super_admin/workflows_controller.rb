class SuperAdmin::WorkflowsController < SuperAdmin::ApplicationController
  def index
    @accounts = Account.order(:name).includes(:t8t_workflows)
  end
end
