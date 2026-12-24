
require 'gosu'

require_relative 'entities/row_item'
require_relative 'player'
require_relative 'fishing_line'
require_relative 'systems/day_night_cycle'
require_relative 'systems/spawn_manager'
require_relative 'systems/collision_system'
require_relative 'systems/catch_resolver'
require_relative 'systems/progression_manager'
require_relative 'systems/shop'
require_relative '../lib/deep_sea/event_bus'
require_relative '../lib/deep_sea/audio_manager'


class GameWindow < Gosu::Window
  WIDTH = 800
  HEIGHT = 600

  BOAT_WIDTH = 90
  BOAT_HEIGHT = 25

  HUD_HEIGHT = 90 #Height in pixels of the top status bar (Heads-Up Display)

  def initialize
    super(WIDTH, HEIGHT) #inheret from the gosu::window super calls 
    self.caption = "Deep Sea Reel-Up"

    @title_font = Gosu::Font.new(26)
    @small_font = Gosu::Font.new(14)
    @item_font = Gosu::Font.new(12)
    
    #game round and its progression set up 
    @progression_manager = ProgressionManager.new
    @round_number = @progression_manager.round_number

    @shop = Shop.new
    @shop_open = false 

    @victory = false

    # Fixed, centered boat.
    @boat_x = (WIDTH - BOAT_WIDTH) / 2
    @boat_y = 135

    @day_night_cycle = DayNightCycle.new

    @spawn_manager = SpawnManager.new(
      screen_width: WIDTH 
    )

    @collision_system = CollisionSystem.new
    @catch_resolver = CatchResolver.new

    @fishing_line = FishingLine.new(
      anchor_x: @boat_x + BOAT_WIDTH / 2.0,
      anchor_y: @boat_y + BOAT_HEIGHT,
      bottom_y: HEIGHT - 10  #will attch the top of the fishing line, to the bottom center of the boat
    )
    @player = Player.new #already handle @health, @xp, @coins, and diamonds

    @fishing_line.apply_rod_level(@player.rod_level)

    @message = ""
    @message_timer_ms = 0
    @game_over = false

    @event_bus = DeepSea::EventBus.new
    @audio_manager = DeepSea::AudioManager.new 

    setup_event_subscribers # Connects @event_bus events to @audio_manager sound triggers (defined in private section below)
    
    #Start the correct music immediately 
    @audio_manager.play_phase(@day_night_cycle.phase_name) 

    @last_update_ms = Gosu.milliseconds
  end


  def update
    current_time = Gosu.milliseconds

    elapsed_ms = [
      current_time - @last_update_ms, 0
    ].max

    @last_update_ms = current_time
    @message_timer_ms = [
      @message_timer_ms - elapsed_ms, 0
    ].max

    if @game_over
      @fishing_line.update(elapsed_ms)
      return #if the player caught, the final bomb that could end the end, the line will first return and tell game over after that 
    end

    return if @shop_open # Pauses normal gameplay if the shop is open

    phase_changed = @day_night_cycle.update(elapsed_ms)

    if phase_changed
      @event_bus.publish(
        :phase_changed,
        phase: @day_night_cycle.phase_name
    )
    end

    @spawn_manager.update(
      elapsed_ms,
      is_day: @day_night_cycle.day?,
      round_number: @round_number
    )

    @fishing_line.update(elapsed_ms) 
   # Stage 1: Check collisions only while descending.
    if @fishing_line.descending?
      item = @collision_system.first_collision(
        @fishing_line, 
        @spawn_manager
      ) 

      if item 
        handle_hook_collision(item) 
      elsif @fishing_line.bottom_reached? 
        #nth caught: retrieve the empty hook 
        begin_retrieval 
      end 
    end 
    # Stage 2: Check if a reeled-in item just reached the boat
    completed_item = @fishing_line.take_completed_item

    if completed_item 
      finish_retrieved_item(completed_item)
    end 
  end

  def draw
    draw_background
    draw_rows
    draw_boat

    @spawn_manager.each_item do |item|
      item.draw(@item_font)
    end

    @fishing_line.draw(@item_font)
    draw_hud
    draw_status_message 

    draw_shop if @shop_open
    draw_game_over_overlay
  end

  def publish_item_event(item, outcome)
    event_name = 
                case item.type 
                when :small_fish, :medium_fish, :rare_fish, :super_fish
                  if outcome.caught
                    :fish_caught
                  elsif item.type == :super_fish
                    :fish_escaped
                  end
                
                when :trash 
                  :trash_caught 
                
                when :bomb 
                  :bomb_caught 

                when :coin, :diamond 
                  :treasure_collected 
                end
      return unless event_name #Exit this method immediately if event_name is false or nil.
    
      #map clean event symbols
    @event_bus.publish( 
      event_name, 
      item_type: item.type,
      caught: outcome.caught
    )
  end 





  def button_down(id)
    case id 
    when Gosu::KB_ESCAPE
      close 

    when Gosu::KB_SPACE   #space-key
      unless @game_over || @shop_open 
        if @fishing_line.cast 
          @event_bus.publish(:cast_started)
        end 
      end 
    
    when Gosu::KB_M
      unless @game_over
        muted = @audio_manager.toggle_mute
        show_message(muted ? "Music muted" : "Music enabled")
      end

    when Gosu::KB_S
      unless @game_over
        @shop_open = !@shop_open 
      
        if @shop_open
          @event_bus.publish(:shop_opened)
        else
          @event_bus.publish(:shop_closed)
        end
      end 

    when Gosu::KB_1 
      puts "Pressed 1"  #must redelete back 
      purchase_upgrade(:rod) if @shop_open

    when Gosu::KB_2
      puts "Pressed 2"
      purchase_upgrade(:lure) if @shop_open 
    
    when Gosu::KB_3 
      puts "Pressed 3"
      purchase_upgrade(:boat) if @shop_open 
    end 
  end

  private

  #game background 
  def draw_background
    sky_color = if @day_night_cycle.day?
                  Gosu::Color.rgb(90, 185, 225)
                else
                  Gosu::Color.rgb(15, 28, 65)
                end

    Gosu.draw_rect(
      0, 0, WIDTH, HEIGHT,
      sky_color, 0
    )

    # Header.
    Gosu.draw_rect(
      0, 0, WIDTH, HUD_HEIGHT,
      Gosu::Color.rgb(12, 35, 62), 8
    )

    # Open water above the first depth row.
    water_color = if @day_night_cycle.day?
                    Gosu::Color.rgb(75, 175, 215)
                  else
                    Gosu::Color.rgb(25, 55, 100)
                  end

    Gosu.draw_rect(
      0, HUD_HEIGHT, WIDTH, 100,
      water_color, 0
    )
  end


  #fishing rows 
  def draw_rows
    @spawn_manager.row_definitions.each do |row|
      Gosu.draw_rect(
        0, row[:top],
        WIDTH, row[:bottom] - row[:top],
        row[:color], 1
      )

      # Row boundary.
      Gosu.draw_rect(
        0, row[:top],
        WIDTH, 2,
        Gosu::Color::WHITE, 2
      )

      @small_font.draw_text(
        row[:name],
        12, row[:top] + 5,
        3, 1, 1, Gosu::Color::WHITE
      )
    end
  end


  #boat
  def draw_boat

    #boat upgrades color 
    wood_color = case @player.boat_style_level
             when 2
               Gosu::Color.rgb(80, 145, 180)
             when 3
               Gosu::Color.rgb(220, 175, 65)
             else
               Gosu::Color.rgb(125, 80, 45)
             end

    # Hull.
    Gosu.draw_triangle(
      @boat_x, @boat_y,
      wood_color,
      @boat_x + BOAT_WIDTH, @boat_y,
      wood_color,
      @boat_x + BOAT_WIDTH - 12,
      @boat_y + BOAT_HEIGHT,
      wood_color,
      4
    )

    Gosu.draw_triangle(
      @boat_x, @boat_y,
      wood_color,
      @boat_x + BOAT_WIDTH - 12,
      @boat_y + BOAT_HEIGHT,
      wood_color,
      @boat_x + 12,
      @boat_y + BOAT_HEIGHT,
      wood_color,
      4
    )

    # Mast.
    Gosu.draw_rect(
      @boat_x + 43, @boat_y - 28,
      4, 29,
      Gosu::Color.rgb(75, 50, 30), 5
    )

    # Sail.
    Gosu.draw_triangle(
      @boat_x + 47, @boat_y - 26,
      Gosu::Color::WHITE,
      @boat_x + 47, @boat_y - 3,
      Gosu::Color::WHITE,
      @boat_x + 68, @boat_y - 3,
      Gosu::Color::WHITE,
      5
    )
  end


  #things for the game 
  def draw_hud
    title = "DEEP SEA REEL-UP"
    title_x = (WIDTH - @title_font.text_width(title)) / 2

    @title_font.draw_text(
      title,
      title_x, 8,
      10, 1, 1, Gosu::Color::WHITE
    )

    # Health icon and value.
    draw_disc(
      17, 63, 6,
      Gosu::Color.rgb(235, 65, 75), 10
    )

    @small_font.draw_text(
      "HP #{@player.health}",
      28, 54, 10, 1, 1, Gosu::Color::WHITE
    )

    # Score.
    @small_font.draw_text(
      "SCORE #{@player.score}",
      112, 54, 10, 1, 1, Gosu::Color::WHITE
    )

    # XP.
    @small_font.draw_text(
      "XP #{@player.xp}",
      220, 54, 10, 1, 1, Gosu::Color::WHITE
    )

    # Coins.
    draw_disc(
      303, 63, 6,
      Gosu::Color.rgb(255, 205, 45), 10
    )

    @small_font.draw_text(
      "COINS #{@player.coins}",
      314, 54, 10, 1, 1, Gosu::Color::WHITE
    )

    # Diamonds.
    draw_diamond_icon(430, 63)

    @small_font.draw_text(
      "DIAMONDS #{@player.diamonds}",
      442, 54, 10, 1, 1, Gosu::Color::WHITE
    )

    # Round indicator on the far right.
    @small_font.draw_text(
      "ROUND #{@round_number}",
      575, 54, 10, 1, 1, Gosu::Color::WHITE
    )

    # Sun in the daytime, full moon at night.
    if @day_night_cycle.day?
      draw_sun_icon(716, 63)
    else
      draw_disc(
        716, 63, 8,
        Gosu::Color.rgb(240, 240, 210), 10
      )
    end

    @small_font.draw_text(
      @day_night_cycle.phase_name,
      730, 54, 10, 1, 1, Gosu::Color::WHITE
    )
  end

  #sun icon inside draw_hud
  def draw_sun_icon(cx, cy)
    color = Gosu::Color.rgb(255, 220, 85)

    Gosu.draw_rect(cx - 1, cy - 12, 2, 5, color, 9)
    Gosu.draw_rect(cx - 1, cy + 7, 2, 5, color, 9)
    Gosu.draw_rect(cx - 12, cy - 1, 5, 2, color, 9)
    Gosu.draw_rect(cx + 7, cy - 1, 5, 2, color, 9)

    draw_disc(cx, cy, 6, color, 10)
  end

  def draw_diamond_icon(cx, cy)
    color = Gosu::Color.rgb(75, 240, 245)

    Gosu.draw_triangle(
      cx, cy - 8, color,
      cx + 7, cy, color,
      cx, cy + 8, color,
      10
    )

    Gosu.draw_triangle(
      cx, cy - 8, color,
      cx, cy + 8, color,
      cx - 7, cy, color,
      10
    )
  end

  def draw_disc(cx, cy, radius, color, z)
    segments = 16

    segments.times do |index|
      angle1 = 2.0 * Math::PI * index / segments
      angle2 = 2.0 * Math::PI * (index + 1) / segments

      x1 = cx + Math.cos(angle1) * radius
      y1 = cy + Math.sin(angle1) * radius
      x2 = cx + Math.cos(angle2) * radius
      y2 = cy + Math.sin(angle2) * radius

      Gosu.draw_triangle(
        cx, cy, color,
        x1, y1, color,
        x2, y2, color,
        z
      )
    end
  end

  #drawing shop 
  
  def draw_shop
    Gosu.draw_rect(
      100, 115, WIDTH - 200, 380,
      Gosu::Color.rgb(18, 35, 60), 30
    )

    title = "EQUIPMENT SHOP"
    @title_font.draw_text(
      title,
      (WIDTH - @title_font.text_width(title)) / 2,
      140, 31, 1, 1, Gosu::Color::WHITE
    )

    rod_cost = @shop.next_cost(@player, :rod)
    lure_cost = @shop.next_cost(@player, :lure)
    boat_cost = @shop.next_cost(@player, :boat)

    lines = [
      "Coins: #{@player.coins}    Diamonds: #{@player.diamonds}",
      "1 - Rod Level #{@player.rod_level} -> #{rod_cost ? "#{rod_cost} coins" : "MAX"}",
      "2 - Lure Level #{@player.lure_level} -> #{lure_cost ? "#{lure_cost} coins" : "MAX"}",
      "3 - Boat Style #{@player.boat_style_level} -> #{boat_cost ? "#{boat_cost} diamonds" : "MAX"}",
      "",
      "Rod: faster descent and retrieval",
      "Lure: improves super-fish catch chance",
      "Boat: cosmetic upgrade only",
      "",
      "Press S to return to the ocean"
    ]

    lines.each_with_index do |line, index|
      @small_font.draw_text(
        line, 145, 200 + index * 28,
        31, 1, 1, Gosu::Color::WHITE
      )
    end
  end


  #status message display  
  def draw_status_message
    return if @message_timer_ms <= 0
    return if @message.empty?

    text_width = @small_font.text_width(@message)
    text_x = (WIDTH - text_width) / 2

    @small_font.draw_text(
      @message,
      text_x, HEIGHT - 28,
      20, 1, 1, Gosu::Color::WHITE
    )
  end

  #game over message 
  def draw_game_over_overlay
    return unless @game_over

    Gosu.draw_rect(
      0, 0, WIDTH, HEIGHT,
      Gosu::Color.rgb(10, 20, 40), 20
    )

    title = @victory ? "CONGRATULATIONS!" : "GAME OVER"
    subtitle =  if @victory
                  "You have mastered the game!"
                else
                  "Final score: #{@player.score}"
                end

    @title_font.draw_text(
      title,
      (WIDTH - @title_font.text_width(title)) / 2,
      HEIGHT / 2 - 40,
      21, 1, 1, Gosu::Color::WHITE
    )

    @small_font.draw_text(
      subtitle,
      (WIDTH - @small_font.text_width(subtitle)) / 2,
      HEIGHT / 2 + 10,
      21, 1, 1, Gosu::Color::WHITE
    )
  end

  # Begin retrieving an item, or an empty hook.
  def begin_retrieval(item = nil)
    started = @fishing_line.start_retrieval(item)

    if started 
      @event_bus.publish(:retrieval_started)
    end 
  end 


  #called only while the hook is descending 
  def handle_hook_collision(item) 
    # Special case: a super fish can escape immediately 
    if @catch_resolver.super_fish_escapes?(item, @player) 
      begin_retrieval 

      @event_bus.publish( 
        :catch_resolved, 
        item_type: item.type, 
        caught: false, 
        message: "Super fish escaped!"
      )

      @event_bus.publish(
        :fish_escaped,
        item_type: item.type, 
        caught: false 
      )

      return 
    end 

    removed = @spawn_manager.remove_item( 
      item, caught: true 
    )
    return unless removed 
    # Attach the item to the returning hook.
    # No XP, coins or penalties are applied yet.
    begin_retrieval(item)
  end 

  # Called when the attached item reaches the boat.
  def finish_retrieved_item(item)
    outcome = @catch_resolver.resolve(
      item,
      @player,
      super_fish_checked: item.type == :super_fish
    )

    # Tell the HUD what happened.
    @event_bus.publish(
      :catch_resolved,
      item_type: item.type,
      caught: outcome.caught,
      message: outcome.message
    )

    # Trigger fish, bomb, trash or treasure audio.
    publish_item_event(item, outcome)

    # Apply game-over state after the item is delivered.
    @game_over = outcome.game_over

    if @game_over
      @audio_manager.stop
    else
      process_progression_events
    end
  end

  #progression manager set  up 
  def process_progression_events 
    events = @progression_manager.update(@player.xp)

    @round_number = @progression_manager.round_number 

    events.each do |event| 
      case event.type 
      when :round_changed 
        @event_bus.publish( 
          :round_changed ,  #spawn-manager receivers the new round on the next update.
          round_number: event.round_number, 
          message: event.message 
        )

      when :victory 
        @victory = true 
        @game_over = true 

        @event_bus.publish(
          :victory, 
          message: event.message 
        )
      end 
    end 
  end 

  #shop purchase method 
  def purchase_upgrade(upgrade_type)
    result = @shop.purchase(@player, upgrade_type)

    @event_bus.publish(
      :shop_purchase,
      upgrade_type: upgrade_type,
      success: result.success,
      message: result.message
    )

    if result.success && upgrade_type == :rod 
      @fishing_line.apply_rod_level(@player.rod_level) 
    end
  end 


  # |data| is used when we need to access info from event 
  # |_data| indicate the paramete is intentionally unused. 
  def setup_event_subscribers 
    #display messages after encounters
    @event_bus.subscribe(:catch_resolved) do |data| 
      show_message(data[:message])
    end 

    # Display messages when rounds change.
    @event_bus.subscribe(:round_changed) do |data| 
      show_message(data[:message])
    end 

     # Display messages when equipment is purchased.
    @event_bus.subscribe(:shop_purchase) do |data|
      show_message(data[:message])
    end 

    #Display messages when the environment changes. 
    @event_bus.subscribe(:phase_changed) do |data| 
      show_message("#{data[:phase]} has started!", 2000)
    end 


    @event_bus.subscribe(:phase_changed) do |data|
      @audio_manager.play_phase(data[:phase])
    end

    #display the victory message
    @event_bus.subscribe(:victory) do |data|
      show_message(data[:message], 5000)
    end
    # Stop ocean music and play the victory sound.
    @event_bus.subscribe(:victory) do |_data|
      @audio_manager.stop
      @audio_manager.play_effect(:victory)
    end

    #A second independent observer for debugging. 
    @event_bus.subscribe(:catch_resolved) do |data|
      puts "[EVENT] #{data[:item_type]}: #{data[:message]}"
    end

    # One consistent sound for all successful fish catches.
    @event_bus.subscribe(:fish_caught) do |_data|
      @audio_manager.play_effect(:fish_caught)
    end 

    # Plays when a super fish escapes.
    @event_bus.subscribe(:fish_escaped) do |_data|
      @audio_manager.play_effect(:fish_escaped)
    end

    # Hazards.
    @event_bus.subscribe(:bomb_caught) do |_data|
      @audio_manager.play_effect(:bomb_caught)
    end

    @event_bus.subscribe(:trash_caught) do |_data|
      @audio_manager.play_effect(:trash_caught)
    end

    # Collectibles.
    @event_bus.subscribe(:treasure_collected) do |data|
      case data[:item_type]
      when :diamond
        @audio_manager.play_effect(:diamond_collected)

      when :coin
        @audio_manager.play_effect(:coin_collected)
      end
    end

    # Shop.
    @event_bus.subscribe(:shop_opened) do |_data|
      @audio_manager.open_shop
    end

    @event_bus.subscribe(:shop_closed) do |_data|
      @audio_manager.close_shop
    end

    # Upgrade purchases.
    @event_bus.subscribe(:shop_purchase) do |data|
      if data[:success]
        @audio_manager.play_effect(:purchase_success)
      else
        @audio_manager.play_effect(:purchase_fail)
      end
    end

    # Round progression.
    @event_bus.subscribe(:round_changed) do |_data|
      @audio_manager.play_effect(:round_changed)
    end
  end 

  def show_message(message, duration_ms = 3000)
    @message = message
    @message_timer_ms = duration_ms
  end
end
