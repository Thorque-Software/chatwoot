class T8t::MarketingTemplates::SyncService
  def initialize(channel:)
    @channel = channel
  end

  def perform
    T8t::MarketingTemplates::MetaApi.new(@channel).validate_credentials
    @channel.sync_templates
    @channel.reload
  rescue T8t::MarketingTemplates::Error
    raise
  rescue StandardError => e
    raise T8t::MarketingTemplates::Error.new('sync_error', message: e.message)
  end
end
