require 'fugit'

class T8t::Workflows::SchedulerJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform(now = Time.current)
    T8t::Workflow.where(enabled: true).includes(:account).find_each do |workflow|
      schedule_nodes(workflow).each do |node|
        next unless due?(node, workflow, now)

        payload = { '__event_type' => 'schedule', 'scheduled_at' => now.iso8601, 'workflow_id' => workflow.id }
        run = workflow.runs.create!(account: workflow.account, status: 'pending', trigger_type: 'schedule', trigger_payload: payload)
        T8t::Workflows::RunJob.perform_later(run.id)
      end
    end
  end

  private

  def schedule_nodes(workflow)
    workflow.trigger_nodes.select { |node| node['type'] == 'trigger.schedule' }
  end

  def due?(node, workflow, now)
    cron = Fugit.parse_cron(node.dig('config', 'cron').to_s)
    return false unless cron

    zone = ActiveSupport::TimeZone[T8t::Setting.for(workflow.account).timezone] || ActiveSupport::TimeZone['UTC']
    cron.match?(now.in_time_zone(zone))
  end
end
