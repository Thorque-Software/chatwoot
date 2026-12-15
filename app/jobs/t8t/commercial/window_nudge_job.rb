# Cada 15 minutos manda los avisos antes de que cierre la ventana de 24 h (funnel_board.window_nudge).
class T8t::Commercial::WindowNudgeJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform
    now = Time.current
    T8t::Setting.with_window_nudge_enabled.includes(:account).find_each do |setting|
      next unless setting.section(:funnel_board)['enabled'] && T8t::Commercial::Lifecycle.enabled?(setting.account)

      candidates(setting.account, now).find_each do |opportunity|
        T8t::Commercial::WindowNudgeService.new(opportunity: opportunity, now: now).perform
      rescue StandardError => e
        Rails.logger.error "T8t window nudge: consulta #{opportunity.id}: #{e.class} #{e.message}"
      end
    end
  end

  private

  # Ventanas todavía abiertas donde el vendedor escribió último.
  def candidates(account, now)
    T8t::Opportunity.where(account: account, state: 'in_progress', last_client_at: (now - 24.hours)..now)
                       .where('last_human_at > last_client_at').includes(conversation: [:inbox, :contact, :assignee])
  end
end
