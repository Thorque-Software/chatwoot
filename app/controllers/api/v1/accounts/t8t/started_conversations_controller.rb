class Api::V1::Accounts::T8t::StartedConversationsController < Api::V1::Accounts::BaseController
  before_action :require_enabled

  def show
    filters = ::T8t::StartedConversations::Filters.new(account: Current.account, params: filter_params)
    return render json: { errors: filters.errors.full_messages }, status: :unprocessable_entity unless filters.valid?

    render json: ::T8t::StartedConversations::Report.new(filters: filters).build
  end

  private

  def require_enabled
    return if ::T8t::Setting.for(Current.account).feature_enabled?(:started_conversations)

    render json: { error: I18n.t('t8t.started_conversations.errors.disabled') }, status: :forbidden
  end

  def filter_params
    params.permit(:since, :until)
  end
end
