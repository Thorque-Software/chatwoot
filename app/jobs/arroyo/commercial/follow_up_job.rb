class Arroyo::Commercial::FollowUpJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform
    Arroyo::Setting.with_follow_ups_enabled.includes(:account).find_each do |setting|
      next unless Arroyo::Commercial::Lifecycle.enabled?(setting.account)

      Arroyo::Commercial::FollowUpDispatchService.new(account: setting.account).perform
    end
  end
end
