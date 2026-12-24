
require_relative '../entities/row_item' #take the items
require_relative '../../lib/deep_sea/movement_strategies'  #take the movement speed


class SpawnManager
  ITEMS_PER_ROW = 10

  ENTRY_CLEARANCE = 70  #ensure that the fish will not spawn too close.
  REFILL_INTERVAL_MS = 150  #500 #swim off fish will refill faster 
  FRAME_DURATION_MS = 1000.0 / 60.0  #60 fps and then 16.67 ms 

  CATCH_REFILL_DELAY_MS = 25_000  #will wait 20 sec and refill it 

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
      day_weights: {
        small_fish: 2.0,
        medium_fish: 44.0,
        rare_fish: 10.0,
        bomb: 20.0,
        trash: 9.0,
        coin: 2.0,
        diamond: 13.0
      }.freeze,
      night_weights: {
        small_fish: 1.0,
        medium_fish: 40.0,
        rare_fish: 15.0,
        bomb: 20.0,
        trash: 10.0,
        coin: 6.0,
        diamond: 8.0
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
    {
      config: config, #fixed setting. 
      items: [],
      refill_elapsed_ms: 0, #stop watch to count up swim off fish. 
      catch_refill_timers: [] #count down timer for fish caught by player
    }
    end

    # Initial horizontal positions are fixed.
    # Item types are selected randomly using row weights.
    @rows.each_with_index do |row_state, row_index|# spawn initial fish for each row
      ITEMS_PER_ROW.times do |slot_index| #each row will have 10 fish at the start of the game
        x_position = slot_index * (
          @screen_width.to_f / ITEMS_PER_ROW
        )#run the block 10 times to spawn 10 fish in each row.
        # to calculate the positon of the fish , where 80 here with 800 width 

        row_state[:items] << build_item(
          row_index, true, x_position
        )
      end
    end
  end

  
  def update(elapsed_ms, is_day:, round_number:)
    frame_scale = elapsed_ms.to_f / FRAME_DURATION_MS #calcaute the frame 

    @rows.each_with_index do |row_state, row_index| #loop all 4 rows, take each setting and look up the current round's speed
      config = row_state[:config]

      multiplier = ROUND_SPEED_MULTIPLIERS.fetch(
        round_number, ROUND_SPEED_MULTIPLIERS[4]
      )

      row_state[:items].each do |item|   # Update movement speed and move all fish.
        strategy_class = movement_strategy_class_for(  # rare and super-r fish will dart when round 3 begin
          item.type , round_number 
        )

        unless item.movement_strategy.is_a?(strategy_class)
          item.movement_strategy = strategy_class.new
        end 
        
        item.speed = config[:base_speed] * multiplier
        item.move(frame_scale)
      end
      
      #checking how many fish have exited the screen and remove thos from the array
      exited_count = row_state[:items].count do |item|
        item.off_screen?(@screen_width)
      end

    # Remove fish that have left the screen.
      row_state[:items].reject! do |item|
        item.off_screen?(@screen_width)
      end

      target = target_population(row_index, is_day)
      timers = row_state[:catch_refill_timers]

    # Count down every pending catch replacement. 
    # Handle delayed respawns for caught fish.
      timers.map! { |remaining| remaining - elapsed_ms } #subtact elapsed time from the timer for each caught fish.

      ready_index = timers.index { |remaining| remaining <= 0 } #scans the array and returns the slot index (0-9) 2 of the first timer that has finished counting down (<= 0). If none have hit 0 yet, ready_index is nil.


      if row_state[:items].length >= target #if row is full or not
      # No replacement is needed if the row already
      # has enough items for the current phase.
        timers.delete_if { |remaining| remaining <= 0 } #throw away the timer that has finished counting down, since the row is already full and no replacement is needed.
    
      # Spawn replacement fish when timers finish.
      elsif !ready_index.nil? && entry_is_clear?(row_state) #did a 25 second timer finish and is the row clear for a new fish to spawn?
        row_state[:items] << build_item(row_index, is_day) #spwan at the left edge.
        timers.delete_at(ready_index) #remove the fish timer from the array so blocking double respawn.
      end

    # Count active fish and pending replacements.
      effective_population =
        row_state[:items].length + timers.length 
    
    # Gradually refill rows to the target population.
      if exited_count > 0 && effective_population < target #fish swim off, not caught, no 25 second detlay and population is now less than 10
        row_state[:refill_elapsed_ms] = 0 #fast refill. 
        
      end

      if effective_population < target #if the row is less than 10, then start counting up the timer to spawn a new fish.
        row_state[:refill_elapsed_ms] += elapsed_ms #adds 16.67 ms to the fast refill stopwatch every frame. 

        if row_state[:refill_elapsed_ms] >= REFILL_INTERVAL_MS &&
           entry_is_clear?(row_state) #if the item is 150ms (9 frame) passed AND no fish is within 70 px from the left edge of the screen, then spawn a new fish.

          row_state[:items] << build_item(row_index, is_day, round_number: round_number)
          row_state[:refill_elapsed_ms] = 0
        end
      else
        row_state[:refill_elapsed_ms] = 0   # Reset refill timer when the row reaches its target population.
      end
    end
  end

  #return the row_def constant of the gamewindow. 
  def row_definitions
    ROW_DEFINITIONS
  end

  # safely loops through every active fish across all 4 rows and hands them one by one to whatever code needs to check or draw them
  #yield = keyword that pauses each_item and jumps to the caller's block and pass itme into the |item|
  def each_item
    @rows.each do |row_state|
      row_state[:items].each do |item|
        yield item
      end
    end
  end

  #deletes a fish from the water and decides whether to trigger a 25-second respawn penalty if caught. 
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

  #row_index (0-3) and is day (T or F) will return the target population for that row.
  def target_population(row_index, is_day)
    return ITEMS_PER_ROW if is_day

    NIGHT_POPULATION_TARGETS.fetch(row_index)
  end
  #row_state current state of the row, will check if any fish is within 70 px from left screen, if yes -> wait, if no -> new fish spawn.
  def entry_is_clear?(row_state)
    row_state[:items].none? do |item|
      item.x < ENTRY_CLEARANCE
    end
  end

  def build_item(row_index, is_day, x_position = nil, round_number: 1) 
    config = ROW_DEFINITIONS.fetch(row_index) #this will get the row definition for the given row index, which contains the weights for the fish, trash, bomb, coin, diamond based on the row and day/night.

    weights = weights_for(row_index, is_day, round_number) #this will get the weights for the fish, trash, bomb, coin, diamond based on the row and day/night and round number.

    item_type = weighted_choice(weights) #this will randomly select the fish type based on the weights defined in the row definition.
    style = RowItem.style_for(item_type) # to get the style of the fish, trash, bomb, coin, diamond from the row_item.rb file

    item_x = x_position.nil? ? -style[:width].to_f : x_position #game start with -width to make sure the fish will not spawn on the screen, but off the screen and then swim in.

    row_height = config[:bottom] - config[:top]  #the height of the row is calculated by subtracting the top position from the bottom position of the row. This will be used to center the fish vertically within the row.
    item_y = config[:top] + (
      (row_height - style[:height]) / 2.0
    )   #center the fish vertically in the row, so that it will not touch the top and bottom of the row.

    #create the actual live fish in memory with its properties and return it to the caller.
    RowItem.new(
      type: item_type,
      x: item_x,
      y: item_y,
      speed: config[:base_speed],
      width: style[:width],
      height: style[:height],
      row_index: row_index, 
      movement_strategy: movement_strategy_class_for(
        item_type, round_number
      ).new
    )
  end

  def weights_for(row_index, is_day, round_number)
    config = ROW_DEFINITIONS.fetch(row_index)  #this will get the row definition for the given row index, which contains the weights for the fish, trash, bomb, coin, diamond based on the row and day/night.

    source_weights = if is_day
                     config[:day_weights]
                   else
                     config[:night_weights]
                   end
                  
    weights= source_weights.dup #to avoid modifying the original hash, we create a duplicate of the source weights.

    #Round 2 and later : increase the relativve chance of trash. 
    if round_number >= 2 && weights.key?(:trash) 
      weights[:trash] *= 1.5 #multiply by 1.5 instead of adding 1.5% cause the selection algo auto normalize the weights againist the total. 
      #for round 3 will be different algorithm 
    end 

    weights 
  end 


  def weighted_choice(weights)
    total_weight = weights.values.sum #add all slices together 
    roll = rand * total_weight #to generate a random number between 0 and the total weight. This will be used to select an item based on its weight.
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
