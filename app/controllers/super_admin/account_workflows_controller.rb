class SuperAdmin::AccountWorkflowsController < SuperAdmin::ApplicationController
  before_action :set_account
  before_action :set_workflow, only: %i[show edit update destroy toggle test]

  def index
    @workflows = @account.t8t_workflows.order(created_at: :desc)
    @templates = T8t::Workflows::Templates.all
    @stats = {
      flows: @workflows.size,
      active: @workflows.count(&:enabled?),
      paused: @workflows.count { |workflow| !workflow.enabled? },
      runs: T8t::WorkflowRun.where(workflow_id: @workflows.map(&:id)).count
    }
  end

  def show
    redirect_to edit_super_admin_account_workflow_path(@account, @workflow)
  end

  def new
    @workflow = @account.t8t_workflows.new(name: 'Nuevo workflow', definition: default_definition)
    render :edit
  end

  def edit; end

  def create
    @workflow = @account.t8t_workflows.new(workflow_params)
    if @workflow.save
      respond_to do |format|
        format.html { redirect_to edit_super_admin_account_workflow_path(@account, @workflow), notice: t('t8t.admin.workflows.saved') }
        format.json { render json: { workflow: workflow_json(@workflow) }, status: :created }
      end
    else
      respond_to do |format|
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: { errors: @workflow.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def update
    if @workflow.update(workflow_params)
      respond_to do |format|
        format.html { redirect_to edit_super_admin_account_workflow_path(@account, @workflow), notice: t('t8t.admin.workflows.saved') }
        format.json { render json: { workflow: workflow_json(@workflow) } }
      end
    else
      respond_to do |format|
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: { errors: @workflow.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def install_template
    template = T8t::Workflows::Templates.fetch(params.require(:template_key), account: @account)
    workflow = @account.t8t_workflows.create!(
      name: template[:name],
      description: template[:description],
      enabled: false,
      definition: template[:definition]
    )
    redirect_to edit_super_admin_account_workflow_path(@account, workflow), notice: t('t8t.admin.workflows.template_installed')
  rescue KeyError
    redirect_to super_admin_account_workflows_path(@account), alert: t('t8t.admin.workflows.unknown_template')
  end

  def destroy
    @workflow.destroy
    redirect_to super_admin_account_workflows_path(@account), notice: t('t8t.admin.workflows.deleted')
  end

  def toggle
    @workflow.update!(enabled: !@workflow.enabled?)
    redirect_to super_admin_account_workflows_path(@account), notice: t('t8t.admin.workflows.toggled')
  end

  def test
    payload = test_payload
    payload['__manual'] = true
    run = @workflow.runs.create!(account: @account, status: 'pending', trigger_type: 'manual', trigger_payload: payload)
    T8t::Workflows::Runner.new(run).perform
    respond_to do |format|
      format.html { redirect_to super_admin_account_workflow_run_path(@account, @workflow, run) }
      format.json { render json: { run: run_json(run.reload) } }
    end
  end

  private

  def set_account
    @account = Account.find(params[:account_id])
  end

  def set_workflow
    @workflow = @account.t8t_workflows.find(params[:id])
  end

  def workflow_params
    permitted = params.permit(:name, :description, :enabled, :definition_json)
    definition = params[:definition].presence || permitted[:definition_json]
    attrs = {
      name: permitted[:name].presence || @workflow&.name || 'Nuevo workflow',
      description: permitted[:description],
      enabled: ActiveModel::Type::Boolean.new.cast(permitted[:enabled]) == true
    }
    if definition.present?
      attrs[:definition] = if definition.is_a?(String)
                             JSON.parse(definition)
                           elsif definition.respond_to?(:to_unsafe_h)
                             definition.to_unsafe_h
                           else
                             definition
                           end
    end
    attrs
  rescue JSON::ParserError
    @workflow&.errors&.add(:definition, 'no es un JSON válido')
    {}
  end

  def default_definition
    {
      'nodes' => [
        { 'id' => 'trigger-1', 'type' => 'trigger.message_created', 'name' => 'Mensaje entrante',
          'config' => { 'direction' => 'incoming', 'only_pending' => false, 'ignore_private' => true },
          'position' => { 'x' => 80, 'y' => 120 } }
      ],
      'edges' => []
    }
  end

  def test_payload
    raw = params[:payload]
    value = raw.is_a?(String) ? JSON.parse(raw.presence || '{}') : raw
    hash = value.respond_to?(:to_unsafe_h) ? value.to_unsafe_h : value.to_h
    hash.deep_stringify_keys
  rescue JSON::ParserError, NoMethodError
    {}
  end

  def workflow_json(workflow)
    {
      id: workflow.id, name: workflow.name, description: workflow.description,
      enabled: workflow.enabled, version: workflow.version, definition: workflow.definition,
      save_url: super_admin_account_workflow_path(@account, workflow),
      edit_url: edit_super_admin_account_workflow_path(@account, workflow),
      test_url: test_super_admin_account_workflow_path(@account, workflow),
      runs_url: super_admin_account_workflow_runs_path(@account, workflow),
      index_url: super_admin_account_workflows_path(@account)
    }
  end

  def run_json(run)
    {
      id: run.id, status: run.status, error: run.error, trigger_type: run.trigger_type,
      started_at: run.started_at, finished_at: run.finished_at,
      url: super_admin_account_workflow_run_path(@account, run.workflow, run),
      steps: run.steps.map do |step|
        { node_id: step.node_id, node_type: step.node_type, status: step.status, output: step.output, error: step.error }
      end
    }
  end
end
