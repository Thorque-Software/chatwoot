# Corre cada hora en punto. Cada cuenta envía solo en la hora local de follow_ups.send_hour_local (por defecto 10).
class T8t::Commercial::FollowUpJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform(now: Time.current)
    T8t::Setting.with_follow_ups_enabled.includes(:account).find_each do |setting|
      next unless T8t::Commercial::Lifecycle.enabled?(setting.account)
      next unless now.in_time_zone(setting.timezone).hour == setting.follow_up_send_hour

      T8t::Commercial::FollowUpDispatchService.new(account: setting.account).perform
    end
  end
end
