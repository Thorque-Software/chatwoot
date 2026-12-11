# Corre cada hora en punto. Cada cuenta envía solo en la hora local de follow_ups.send_hour_local (por defecto 10).
class Arroyo::Commercial::FollowUpJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform(now: Time.current)
    Arroyo::Setting.with_follow_ups_enabled.includes(:account).find_each do |setting|
      next unless Arroyo::Commercial::Lifecycle.enabled?(setting.account)
      next unless now.in_time_zone(setting.timezone).hour == setting.follow_up_send_hour

      Arroyo::Commercial::FollowUpDispatchService.new(account: setting.account).perform
    end
  end
end
