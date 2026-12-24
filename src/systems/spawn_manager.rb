require_relative '../entities/row_item'
require_relative '../../lib/deep_sea/movement_strategies'


class SpawnManager
  ITEMS_PER_ROW = 10

  ENTRY_CLEARANCE = 70
  REFILL_INTERVAL_MS = 150
  FRAME_DURATION_MS = 1000.0 / 60.0

  CATCH_REFILL_DELAY_MS = 25_000  # Caught items reserve their slot for 25 seconds.

  ROUND_SPEED_MULTIPLIERS = {
    1 => 1.0,
    2 => 1.15,
    3 => 1.30,
    4 => 1.35
  }.freeze

  NIGHT_POPULATION_TARGETS = [5, 4, 4, 6].freeze

  ROW_DEFINITIONS = [
    {
      name: "SHALLOW",
      top: 190, bottom: 290,
      base_speed: 1.8,
      color: Gosu::Color.rgb(150, 220, 235),
      day_weights: {
        small_fish: 89.7,
        medium_fish: 5.0,
        rare_fish: 0.3,
        trash: 5.0
      }.freeze,
      night_weights: {
        small_fish: 80.0,
        medium_fish: 10.0,
        rare_fish: 2.0,
        trash: 8.0
      }.freeze
    }.freeze,

    {
      name: "REEF",
      top: 290, bottom: 390,
      base_speed: 2.0,
      color: Gosu::Color.rgb(95, 185, 220),
      day_weights: {
        small_fish: 30.0,
        medium_fish: 40.0,
        rare_fish: 2.0,
        trash: 20.0,
        bomb: 5.0,
        coin: 3.0
      }.freeze,
      night_weights: {
        small_fish: 20.0,
        medium_fish: 35.0,
        rare_fish: 5.0,
        trash: 25.0,
        bomb: 5.0,
        coin: 10.0
      }.freeze
    }.freeze,

    {
      name: "DEEP SEA",
      top: 390, bottom: 490,
      base_speed: 2.2,
      color: Gosu::Color.rgb(50, 125, 180),
      # Split the existing treasure weight evenly between coins and diamonds.
      day_weights: {
        small_fish: 2.0,
        medium_fish: 45.0,
        rare_fish: 10.0,
        bomb: 20.0,
        trash: 10.0,
        coin: 4.0,
        diamond: 9.0
      }.freeze,
      night_weights: {
        small_fish: 1.0,
        medium_fish: 40.0,
        rare_fish: 15.0,
        bomb: 20.0,
        trash: 10.0,
        coin: 7.0,
        diamond: 7.0
      }.freeze
    }.freeze,

    {
      name: "ABYSS",
      top: 490, bottom: 600,
      base_speed: 2.4,
      color: Gosu::Color.rgb(25, 55, 105),
      day_weights: {
        rare_fish: 50.0,
        super_fish: 10.0,
        trash: 10.0,
        bomb: 20.0,
        diamond: 10.0
      }.freeze,
      night_weights: {
        rare_fish: 45.0,
        super_fish: 15.0,
        trash: 10.0,
        bomb: 20.0,
        diamond: 10.0
      }.freeze
    }.freeze
  ].freeze

  def initialize(screen_width:)
    @screen_width = screen_width

    @rows = ROW_DEFINITIONS.map do |config|
      { config: config, items: [], refill_elapsed_ms: 0, catch_refill_timers: [] }
    end

    # Initial horizontal positions are fixed.
    # Item types are selected randomly using row weights.
    @rows.each_with_index do |row_state, row_index|
      ITEMS_PER_ROW.times do |slot_index|
        x_position = slot_index * (
          @screen_width.to_f / ITEMS_PER_ROW
        )

        row_state[:items] << build_item(
          row_index, true, x_position, round_number: 1
        )
      end
    end
  end


  def update(elapsed_ms, is_day:, round_number:)
    frame_scale = elapsed_ms.to_f / FRAME_DURATION_MS

    @rows.each_with_index do |row_state, row_index|
      config = row_state[:config]

      multiplier = ROUND_SPEED_MULTIPLIERS.fetch(
        round_number, ROUND_SPEED_MULTIPLIERS[4]
      )

      row_state[:items].each do |item|   # Update movement speed and move all fish.
        strategy_class = movement_strategy_class_for(
          item.type, round_number
        )

        unless item.movement_strategy.is_a?(strategy_class)
          item.movement_strategy = strategy_class.new
        end

        item.speed = config[:base_speed] * multiplier
        item.move(frame_scale)
      end

      exited_count = row_state[:items].count do |item|
        item.off_screen?(@screen_width)
      end

      # Remove fish that have left the screen.
      row_state[:items].reject! do |item|
        item.off_screen?(@screen_width)
      end

      target = target_population(row_index, is_day)
      timers = row_state[:catch_refill_timers]

      # Advance the replacement timers independently of ordinary refills.
      timers.map! { |remaining| remaining - elapsed_ms }

      ready_index = timers.index { |remaining| remaining <= 0 }

      if row_state[:items].length >= target
        # A switch to night can lower the population target.
        timers.delete_if { |remaining| remaining <= 0 }

      # Apply the current phase and round, even if they changed during the delay.
      elsif !ready_index.nil? && entry_is_clear?(row_state)
        row_state[:items] << build_item(row_index, is_day, round_number: round_number)
        timers.delete_at(ready_index)
      end

      # Count active fish and pending replacements.
      effective_population =
        row_state[:items].length + timers.length

      # Gradually refill rows to the target population.
      if exited_count > 0 && effective_population < target
        row_state[:refill_elapsed_ms] = 0
      end

      if effective_population < target
        row_state[:refill_elapsed_ms] += elapsed_ms

        if row_state[:refill_elapsed_ms] >= REFILL_INTERVAL_MS &&
           entry_is_clear?(row_state)

          row_state[:items] << build_item(row_index, is_day, round_number: round_number)
          row_state[:refill_elapsed_ms] = 0
        end
      else
        row_state[:refill_elapsed_ms] = 0   # Reset refill timer when the row reaches its target population.
      end
    end
  end


  def row_definitions
    ROW_DEFINITIONS
  end

  # The drawing code can access items without modifying
  # the spawning manager's internal arrays.
  def each_item
    @rows.each do |row_state|
      row_state[:items].each do |item|
        yield item
      end
    end
  end

  def remove_item(item, caught: true)
    row_state = @rows[item.row_index]
    return false unless row_state

    removed = row_state[:items].delete(item)
    return false unless removed

    if caught
      row_state[:catch_refill_timers] <<
        CATCH_REFILL_DELAY_MS
    end

    true
  end

  private

  def target_population(row_index, is_day)
    return ITEMS_PER_ROW if is_day

    NIGHT_POPULATION_TARGETS.fetch(row_index)
  end

  def entry_is_clear?(row_state)
    row_state[:items].none? do |item|
      item.x < ENTRY_CLEARANCE
    end
  end

  def build_item(row_index, is_day, x_position = nil, round_number:)
    config = ROW_DEFINITIONS.fetch(row_index)

    weights = weights_for(row_index, is_day, round_number)

    item_type = weighted_choice(weights)
    style = RowItem.style_for(item_type)

    item_x = x_position.nil? ? -style[:width].to_f : x_position

    row_height = config[:bottom] - config[:top]
    item_y = config[:top] + (
      (row_height - style[:height]) / 2.0
    )

    RowItem.new(
      type: item_type,
      x: item_x,
      y: item_y,
      speed: config[:base_speed] * ROUND_SPEED_MULTIPLIERS.fetch(round_number, ROUND_SPEED_MULTIPLIERS[4]),
      width: style[:width],
      height: style[:height],
      row_index: row_index,
      movement_strategy: movement_strategy_class_for(
        item_type, round_number
      ).new
    )
  end

  def weights_for(row_index, is_day, round_number)
    config = ROW_DEFINITIONS.fetch(row_index)

    weights = config.fetch(is_day ? :day_weights : :night_weights).dup
    # These are relative weights. The selection below normalises against their sum.
    weights[:trash] *= 1.5 if round_number >= 2 && weights.key?(:trash)
    weights
  end

  def weighted_choice(weights)
    total_weight = weights.values.sum
    roll = rand * total_weight
    cumulative_weight = 0.0

    weights.each do |item_type, weight|
      cumulative_weight += weight

      return item_type if roll < cumulative_weight
    end

    # Fallback for floating-point edge cases.
    weights.keys.last
  end

  def movement_strategy_class_for(item_type, round_number)
    darting_types = [:rare_fish, :super_fish]

    if round_number >= 3 && darting_types.include?(item_type)
      DeepSea::DartingSwim
    else
      DeepSea::StraightSwim
    end
  end
end
