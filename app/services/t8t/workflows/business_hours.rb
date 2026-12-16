class T8t::Workflows::BusinessHours
  def initialize(schedule, timezone:)
    @schedule = schedule.is_a?(Hash) ? schedule.deep_stringify_keys : {}
    @timezone = timezone
  end

  def open?(now = Time.current)
    local = now.in_time_zone(@timezone)
    return false unless days.include?(local.wday)

    minutes = (local.hour * 60) + local.min
    ranges.any? { |range| minutes >= parse_time(range['start']) && minutes < parse_time(range['end']) }
  end

  private

  def days
    days = Array(@schedule['days']).map(&:to_i)
    days.presence || [1, 2, 3, 4, 5, 6]
  end

  def ranges
    ranges = Array(@schedule['ranges']).select { |range| range.is_a?(Hash) }
    ranges.presence || [{ 'start' => '08:30', 'end' => '12:00' }, { 'start' => '16:30', 'end' => '20:30' }]
  end

  def parse_time(value)
    hour, minute = value.to_s.split(':').map(&:to_i)
    ((hour || 0) * 60) + (minute || 0)
  end
end
