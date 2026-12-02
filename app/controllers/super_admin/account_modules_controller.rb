class SuperAdmin::AccountModulesController < SuperAdmin::ApplicationController
  before_action :set_account
  before_action :set_config

  def show
    @modules = Thorque::Modules.all
    @users = @account.users.order(:name)
    @inboxes = @account.inboxes.order(:name)
  end

  def update
    if params[:section] == 'account'
      update_account
    else
      update_module
    end
  rescue JSON::ParserError, ActionController::ParameterMissing
    redirect_to account_modules_path, alert: t('thorque.admin.modules.invalid_json')
  end

  private

  def set_account
    @account = Account.find(params[:account_id])
  end

  def set_config
    @config = Thorque::AccountConfig.for(@account)
  end

  def update_module
    key = params.require(:module)
    return redirect_to(account_modules_path, alert: t('thorque.admin.modules.unknown_module')) unless Thorque::Modules.registered?(key)

    changes = parse_json(params[:config_json])
    changes['enabled'] = ActiveModel::Type::Boolean.new.cast(params[:enabled]) == true
    @config.update_module(key, changes)
    save_config
  end

  def update_account
    changes = { 'labels' => parse_json(params.require(:labels_json)) }
    timezone = params[:timezone].presence
    changes['timezone'] = timezone if timezone

    @config.merge_raw_config(changes)
    update_meta_ads_token
    save_config
  end

  def update_meta_ads_token
    if params[:clear_meta_ads_token].to_s == '1'
      @config.meta_ads_token = nil
    else
      token = params[:meta_ads_token].to_s.strip
      @config.meta_ads_token = token if token.present?
    end
  end

  def parse_json(value)
    parsed = JSON.parse(value.presence || '{}')
    raise JSON::ParserError, 'expected an object' unless parsed.is_a?(Hash)

    parsed
  end

  def save_config
    if @config.save
      redirect_to account_modules_path, notice: t('thorque.admin.modules.saved')
    else
      redirect_to account_modules_path, alert: @config.errors.full_messages.to_sentence
    end
  end

  def account_modules_path
    super_admin_account_modules_path(@account)
  end
end
