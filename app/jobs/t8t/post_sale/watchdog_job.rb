class T8t::PostSale::WatchdogJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform
    watched = T8t::FollowUp.where(status: %w[awaiting_plan scheduled queued sent]).or(T8t::FollowUp.where(manual_status: 'pending'))
    watched.includes(purchase: [:account, :conversation, :contact]).find_each do |follow_up|
      T8t::PostSale::WatchdogService.new(follow_up: follow_up).perform
    end
  end
end
