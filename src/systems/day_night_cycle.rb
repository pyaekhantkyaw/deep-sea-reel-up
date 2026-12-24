
class DayNightCycle
  DAY_DURATION_MS = 120_000 #original 120,000
  NIGHT_DURATION_MS = 60_000  # =60000

  def initialize
    @is_day = true
    @elapsed_ms = 0
  end

  def update(elapsed_ms)
    previous_phase = @is_day
    @elapsed_ms += elapsed_ms

    loop do
      duration = if @is_day
                   DAY_DURATION_MS
                 else
                   NIGHT_DURATION_MS
                 end

      break if @elapsed_ms < duration

      @elapsed_ms -= duration
      @is_day = !@is_day
    end

    previous_phase != @is_day
  end

  def day?
    @is_day
  end

  def phase_name
    @is_day ? "DAY" : "NIGHT"
  end
end
