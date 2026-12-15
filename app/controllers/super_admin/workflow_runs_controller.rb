class SuperAdmin::WorkflowRunsController < SuperAdmin::ApplicationController
  before_action :set_account
  before_action :set_workflow

  def index
    @runs = @workflow.runs.recent.includes(:steps).limit(100)
  end

  def show
    @run = @workflow.runs.find(params[:id])
    @steps = @run.steps
  end

  private

  def set_account
    @account = Account.find(params[:account_id])
  end

  def set_workflow
    @workflow = @account.t8t_workflows.find(params[:workflow_id])
  end
end
