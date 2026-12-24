require 'gosu'

class FishingLine
  #constants 
  FRAME_DURATION_MS = 1000.0 / 60.0 #a smooth 60 fps

  # Initial movement settings, to be tuned through testing.
  DEFAULT_DESCENT_SPEED = 8.5 #pixels per frame, 7.2 * 60 = 432 pixels per second
  DEFAULT_RETRIEVAL_SPEED = 7.0 #pixels per frame, 5.8 * 60 = 348 pixels per second

  HOOK_WIDTH = 8 #pixels
  HOOK_HEIGHT = 10 #pixels

  #value for shop 
  ROD_SPEED_MULTIPLIERS = {
  1 => 1.0,
  2 => 1.15,
  3 => 1.30
  }.freeze

  attr_reader :state, :hook_x, :hook_y, :caught_item, :previous_hook_y    #accessing read only method 
              
  def initialize(
    anchor_x:, #starting position x of the hook
    anchor_y:,# starting position y of the hook
    bottom_y:, # max y position (for hook to reach)
    descent_speed: DEFAULT_DESCENT_SPEED, #speed moving downward 
    retrieval_speed: DEFAULT_RETRIEVAL_SPEED #speed moving upward
  )
  #position setup for the hook
    @anchor_x = anchor_x.to_f #auto changing to the decimal 
    @anchor_y = anchor_y.to_f
    @bottom_y = bottom_y.to_f

    #remeber the starting position of the hook 
    @hook_x = @anchor_x
    @hook_y = @anchor_y
    
    @previous_hook_y = @hook_y 

    @base_descent_speed = descent_speed
    @base_retrieval_speed = retrieval_speed

    apply_rod_level(1)

    @state = :idle #player to cast 
    @completed_item = nil
    @caught_item = nil
  end

  # Start a cast only when the line is idle. Check that the hook is idle.
#Move hook back to the top. Clear any old caught fish. Start the hook descending. Return true to indicate success.
  def cast
    return false unless idle? # same as if !idle? return false 

    @hook_y = @anchor_y 
    @previous_hook_y = @hook_y  #ensure the starting position to be here before it moves
    @caught_item = nil #clear any old caught fish
    @state = :descending #changing to the descending state to move down the hook
    @completed_item = nil #wipe out the fish the hook has already caught and pulled up to the boat.
    true
  end

  # Advance the fishing line according to elapsed time which is 60 fps.
  def update(elapsed_ms)
    return if idle?  #will do nth if the hook is idle  same as if idle? return end 

    @previous_hook_y = @hook_y

    #delta time multipler to make the hook move at a consistent speed regardless of frame rate
    frame_scale = elapsed_ms.to_f / FRAME_DURATION_MS  # if game run smooth, then 1.0 speed : if lag then 33.33 ms and then frame scale is 2.0 
    frame_scale = [[frame_scale, 0.0].max, 5.0].min  #force to stay between 0.0 and 5.0 to avoid extreme values that could cause the hook to move too fast or too slow.

    case @state #track the stat
    when :descending
      update_descent(frame_scale)
    when :retrieving
      update_retrieval(frame_scale)
    end
  end

  # Called later by the catch/collision systems.
  # Pass an item if it is being pulled up.
  # Pass nil for an empty retrieval.
  def start_retrieval(item = nil)  #if nth caught pull back up 
    return false unless descending?

    @caught_item = item
    @state = :retrieving

    position_caught_item
    true
  end

  def idle?
    @state == :idle
  end

  def descending?
    @state == :descending
  end

  def retrieving?
    @state == :retrieving
  end

  def bottom_reached?
    descending? && @hook_y >= @bottom_y
  end 

  # Draw the fishing line, hook, and any attached item.
  def draw(font)
    #return if idle?  <--- reuse back if u wanna dim the hook 

    line_color = Gosu::Color::WHITE

    Gosu.draw_line(
      @anchor_x, @anchor_y, line_color,
      @hook_x, @hook_y, line_color,
      10
    )

    # The caught item follows the hook during retrieval.
    @caught_item.draw(font) if @caught_item

    # Simple hook graphic.
    Gosu.draw_line(
      @hook_x, @hook_y, line_color,
      @hook_x + 7, @hook_y + 5, line_color,
      11
    )

    Gosu.draw_line(
      @hook_x + 7, @hook_y + 5, line_color,
      @hook_x + 2, @hook_y + 9, line_color,
      11
    )

    Gosu.draw_rect(
      @hook_x - 1, @hook_y,
      3, 5,
      Gosu::Color::WHITE, 11
    )
  end

  #making rod to increase decent and retrievel speed to be faster with upgrades 
  #lure has already increase the probability of catching super fish in the Catch Resolver
  def apply_rod_level(level) 
    multiplier = ROD_SPEED_MULTIPLIERS.fetch(level, 1.0)
    @descent_speed = @base_descent_speed * multiplier 
    @retrieval_speed = @base_retrieval_speed * multiplier 
  end 

  # Returns the item that has reached the boat.
# Clears it immediately to prevent duplicate rewards.
  def take_completed_item
    item = @completed_item
    @completed_item = nil
    item
  end


  private

  #system for the hook to go down until the end 
  def update_descent(frame_scale)
    @hook_y += @descent_speed * frame_scale
    @hook_y = @bottom_y if @hook_y >= @bottom_y
  end

  #move the hook up, keep the caught fish and then return hook to normal speed 
  def update_retrieval(frame_scale)
    @hook_y -= @retrieval_speed * frame_scale

    position_caught_item  #keep the caught fish attched to the hook 

    if @hook_y <= @anchor_y
      @hook_y = @anchor_y

      @completed_item = @caught_item   # Preserve the item before clearing the hook.

      @caught_item = nil #if hook snaped back to the anchor then release the fish and stop moving to idle state
      @state = :idle
    end
  end

  def position_caught_item
    return unless @caught_item  
    #if nth was caught then do nth, if fish was caught then move the fish with the hook
    item_width = @caught_item.width || 36
    item_height = @caught_item.height || 18

    @caught_item.x = @hook_x - item_width / 2.0  #to move center lines up the hook 
    @caught_item.y = @hook_y - item_height / 2.0  #the hook caught the fish vertically 
  end
end
