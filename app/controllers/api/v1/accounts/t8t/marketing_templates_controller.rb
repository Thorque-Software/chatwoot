class Api::V1::Accounts::T8t::MarketingTemplatesController < Api::V1::Accounts::BaseController
  before_action :require_enabled
  before_action :check_admin_authorization?, only: %i[create sync]
  rescue_from ::T8t::MarketingTemplates::Error, with: :render_error

  def index
    render json: {
      inboxes: whatsapp_inboxes.map { |inbox| presenter.inbox(inbox) },
      can_manage: Current.account_user.administrator?
    }
  end

  def create
    inbox = whatsapp_inbox
    template = ::T8t::MarketingTemplates::CreateService.new(channel: inbox.channel, params: template_params).perform
    render json: { template: template, inbox: presenter.inbox(inbox.reload) }, status: :created
  end

  def sync
    inbox = whatsapp_inbox
    ::T8t::MarketingTemplates::SyncService.new(channel: inbox.channel).perform
    render json: { inbox: presenter.inbox(inbox.reload) }
  end

  private

  def require_enabled
    return if setting.module_enabled?(:marketing_templates)

    raise ::T8t::MarketingTemplates::Error, 'disabled'
  end

  def setting
    @setting ||= ::T8t::Setting.for(Current.account)
  end

  def whatsapp_inboxes
    inboxes = Current.account.inboxes.where(channel_type: 'Channel::Whatsapp').includes(:channel).order(:name)
    inboxes.select { |inbox| cloud_channel?(inbox) }
  end

  def whatsapp_inbox
    inbox = Current.account.inboxes.find(params.require(:inbox_id))
    raise ::T8t::MarketingTemplates::Error, 'not_cloud' unless cloud_channel?(inbox)

    inbox
  end

  def cloud_channel?(inbox)
    inbox.channel.is_a?(Channel::Whatsapp) && inbox.channel.provider == 'whatsapp_cloud'
  end

  def presenter
    @presenter ||= ::T8t::MarketingTemplates::Presenter.new
  end

  def template_params
    permitted = params.permit(
      :inbox_id, :name, :language, :parameter_format, :header_text, :body_text, :footer_text,
      buttons: %i[type text url phone_number example]
    )
    result = permitted.to_h
    result['examples'] = params[:examples].to_unsafe_h if params[:examples].present?
    result
  end

  def render_error(error)
    body = error.errors.present? ? { errors: error.errors } : { errors: [error.message] }
    render json: body, status: error.status
  end
end
