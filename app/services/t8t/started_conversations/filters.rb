class T8t::StartedConversations::Filters
  include ActiveModel::Validations

  MAX_RANGE_DAYS = 366
  DATE_FORMAT = /\A\d{4}-\d{2}-\d{2}\z/

  attr_reader :account, :params, :setting

  validate :validate_dates

  def initialize(account:, params:)
    @account = account
    @params = params
    @setting = T8t::Setting.for(account)
  end

  def timezone
    @timezone ||= ActiveSupport::TimeZone[setting.config['timezone']] || ActiveSupport::TimeZone['America/Argentina/Buenos_Aires']
  end

  def since_date
    Date.iso8601(params[:since])
  end

  def until_date
    Date.iso8601(params[:until])
  end

  def time_range
    timezone.parse(params[:since]).beginning_of_day..timezone.parse(params[:until]).end_of_day
  end

  def inbox_ids
    configured = Array(setting.module_config(:started_conversations)['inbox_ids']).map(&:to_i)
    available = account.inboxes.where(channel_type: 'Channel::Whatsapp').pluck(:id)
    configured.empty? ? available : configured & available
  end

  def read_attribute_for_validation(key)
    params[key]
  end

  private

  def validate_dates
    return errors.add(:since, :invalid) unless valid_date?(params[:since])
    return errors.add(:until, :invalid) unless valid_date?(params[:until])

    errors.add(:until, :invalid) unless (0...MAX_RANGE_DAYS).cover?((until_date - since_date).to_i)
  end

  def valid_date?(value)
    Date.iso8601(value.to_s) if value.to_s.match?(DATE_FORMAT)
  rescue Date::Error
    false
  end
end
