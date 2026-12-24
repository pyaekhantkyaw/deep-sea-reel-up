# frozen_string_literal: true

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
require_relative 'ui/ocean_view'

class GameWindow < Gosu::Window
  WIDTH = 800
  HEIGHT = 600
  SURFACE = 160

  attr_reader :screen, :player, :spawn_manager, :fishing_line, :day_night_cycle,
              :round_number, :shop, :audio_manager, :message, :notice_color,
              :fish_count, :casts, :trip_ms, :victory, :back_screen, :best_score, :splash_at

  # All input routes use the same actions. An overlay cannot accidentally
  # cast, spend money, or restart the active round underneath it.
  KEYS = {
    title: { Gosu::KB_SPACE => :start, Gosu::KB_RETURN => :start,
             Gosu::KB_H => :guide, Gosu::KB_ESCAPE => :quit },
    playing: { Gosu::KB_SPACE => :cast, Gosu::KB_H => :guide, Gosu::KB_S => :shop,
               Gosu::KB_P => :pause, Gosu::KB_ESCAPE => :pause },
    shop: { Gosu::KB_1 => :rod, Gosu::KB_2 => :lure, Gosu::KB_3 => :boat,
            Gosu::KB_S => :back, Gosu::KB_ESCAPE => :back },
    guide: { Gosu::KB_H => :back, Gosu::KB_ESCAPE => :back, Gosu::KB_RETURN => :back },
    paused: { Gosu::KB_P => :resume, Gosu::KB_SPACE => :resume, Gosu::KB_ESCAPE => :resume,
              Gosu::KB_H => :guide, Gosu::KB_Q => :confirm_leave },
    confirm: { Gosu::KB_ESCAPE => :cancel, Gosu::KB_Q => :title },
    results: { Gosu::KB_R => :start, Gosu::KB_RETURN => :start, Gosu::KB_ESCAPE => :title }
  }.each_value(&:freeze).freeze

  def initialize
    super(WIDTH, HEIGHT)
    self.caption = 'Deep Sea Reel-Up'
    @shop = Shop.new
    @collision_system = CollisionSystem.new
    @catch_resolver = CatchResolver.new
    @audio_manager = DeepSea::AudioManager.new
    @event_bus = DeepSea::EventBus.new
    setup_event_subscribers
    @view = DeepSea::OceanView.new
    @best_score = 0
    show_title
  end

  def draw
    @view.draw(self)
  end

  def needs_cursor?
    true
  end

  def button_down(id)
    return @audio_manager.toggle_mute if id == Gosu::KB_M
    id = Gosu::KB_RETURN if id == Gosu::KB_ENTER
    action = if id == Gosu::MS_LEFT
               @view.action_at(mouse_x, mouse_y)
             else
               KEYS.fetch(@screen)[id]
             end
    perform(action) if action
  end

  def lose_focus
    change_screen(:paused) if @screen == :playing
  end

  def update
    now = Gosu.milliseconds
    elapsed_ms = [now - @last_update_ms, 0].max
    @last_update_ms = now
    return unless %i[playing shop].include?(@screen)

    @message_timer_ms = [@message_timer_ms - elapsed_ms, 0].max
    @message = nil if @message_timer_ms <= 0
    return if @screen == :shop

    @trip_ms += elapsed_ms
    if @day_night_cycle.update(elapsed_ms)
      @event_bus.publish(:phase_changed, phase: @day_night_cycle.phase_name)
    end
    @spawn_manager.update(elapsed_ms, is_day: @day_night_cycle.day?, round_number: @round_number)
    @fishing_line.update(elapsed_ms)

    if @fishing_line.descending?
      item = @collision_system.first_collision(@fishing_line, @spawn_manager)
      if item
        handle_hook_collision(item)
      elsif @fishing_line.bottom_reached?
        begin_retrieval
      end
    end

    completed_item = @fishing_line.take_completed_item
    finish_retrieved_item(completed_item) if completed_item
  end

  private

  def change_screen(screen)
    @screen = screen
    @view.clear_actions
    # Never charge time spent in menus or out of focus to the next frame.
    @last_update_ms = Gosu.milliseconds
  end

  def show_title
    @audio_manager.stop
    @audio_manager.play_phase(:day)
    change_screen(:title)
  end

  # Only per-trip state is rebuilt. Reuse the loaded artwork, sounds and
  # event subscriptions so restart never duplicates listeners or rewards.
  def start_trip
    @audio_manager.stop unless @screen == :title
    @player = Player.new
    @progression_manager = ProgressionManager.new
    @round_number = @progression_manager.round_number
    @day_night_cycle = DayNightCycle.new
    @spawn_manager = SpawnManager.new(screen_width: WIDTH)
    @fishing_line = FishingLine.new(anchor_x: WIDTH / 2, anchor_y: SURFACE, bottom_y: HEIGHT - 10)
    @fishing_line.apply_rod_level(@player.rod_level)
    @fish_count = @casts = @trip_ms = 0
    @splash_at = nil
    @victory = @game_over = false
    @message = nil
    @message_timer_ms = 0
    @audio_manager.play_phase(@day_night_cycle.phase_name)
    change_screen(:playing)
  end

  def perform(action)
    case action
    when :start then start_trip
    when :title then show_title
    when :quit then close
    when :music then @audio_manager.toggle_mute
    when :guide
      @back_screen = @screen
      change_screen(:guide)
    when :pause, :cancel then change_screen(:paused)
    when :confirm_leave then change_screen(:confirm)
    when :resume then change_screen(:playing)
    when :cast
      if @fishing_line.cast
        @casts += 1
        @event_bus.publish(:cast_started)
      end
    when :shop
      @message = nil
      @event_bus.publish(:shop_opened)
      change_screen(:shop)
    when :back
      if @screen == :shop
        @event_bus.publish(:shop_closed)
        @message = nil
        change_screen(:playing)
      else
        change_screen(@back_screen)
      end
    when :rod, :lure, :boat
      purchase_upgrade(action) if @screen == :shop
    end
  end

  def begin_retrieval(item = nil)
    @event_bus.publish(:retrieval_started) if @fishing_line.start_retrieval(item)
  end

  def handle_hook_collision(item)
    if @catch_resolver.super_fish_escapes?(item, @player)
      begin_retrieval
      @event_bus.publish(:catch_resolved, item_type: item.type, caught: false,
                         message: 'Super fish escaped! Upgrade your lure.')
      @event_bus.publish(:fish_escaped, item_type: item.type, caught: false)
    elsif @spawn_manager.remove_item(item, caught: true)
      begin_retrieval(item)
    end
  end

  def finish_retrieved_item(item)
    # The lure check was already made when the hook first hit the fish.
    outcome = @catch_resolver.resolve(item, @player, super_fish_checked: item.type == :super_fish)
    @event_bus.publish(:catch_resolved, item_type: item.type, caught: outcome.caught,
                       message: outcome.message)
    event = case item.type
            when :coin, :diamond then :treasure_collected
            when :trash then :trash_caught
            when :bomb then :bomb_caught
            when :small_fish, :medium_fish, :rare_fish, :super_fish
              outcome.caught ? :fish_caught : :fish_escaped
            end
    @event_bus.publish(event, item_type: item.type, caught: outcome.caught) if event
    return finish_trip(false) if outcome.game_over

    events = @progression_manager.update(@player.xp)
    @round_number = @progression_manager.round_number
    events.each do |e|
      finish_trip(true) if e.type == :victory
      @event_bus.publish(e.type, round_number: e.round_number, message: e.message)
    end
  end

  def finish_trip(won)
    @game_over = true
    @victory = won
    @best_score = [@best_score, @player.score].max
    @audio_manager.stop
    change_screen(:results)
  end

  def purchase_upgrade(type)
    result = @shop.purchase(@player, type)
    @event_bus.publish(:shop_purchase, upgrade_type: type, success: result.success, message: result.message)
    @fishing_line.apply_rod_level(@player.rod_level) if result.success && type == :rod
  end

  def setup_event_subscribers
    %i[cast_started catch_resolved].each do |event|
      @event_bus.subscribe(event) { @splash_at = @trip_ms }
    end
    @event_bus.subscribe(:catch_resolved) do |data|
      bad = !data[:caught] || %i[bomb trash].include?(data[:item_type])
      reward = CatchResolver::FISH_REWARDS[data[:item_type]] if data[:caught]
      if reward
        gains = ["+#{reward[:xp]} XP"]
        gains << "+#{reward[:coins]} coins" if reward[:coins].positive?
        show_message("#{reward[:label]}   #{gains.join('   ')}")
      else
        show_message(data[:message], bad ? :warning : :good)
      end
    end
    @event_bus.subscribe(:fish_caught) { @fish_count += 1 }
    @event_bus.subscribe(:phase_changed) do |data|
      @audio_manager.play_phase(data[:phase])
      show_message(data[:phase] == 'DAY' ? 'Sunrise! The shoals return.' : 'Nightfall! Watch for super fish.')
    end
    @event_bus.subscribe(:round_changed) { |data| show_message(data[:message], :gold) }
    %i[fish_caught fish_escaped bomb_caught trash_caught round_changed victory].each do |event|
      @event_bus.subscribe(event) { @audio_manager.play_effect(event) }
    end
    @event_bus.subscribe(:treasure_collected) do |data|
      @audio_manager.play_effect(data[:item_type] == :coin ? :coin_collected : :diamond_collected)
    end
    @event_bus.subscribe(:shop_opened) { @audio_manager.open_shop }
    @event_bus.subscribe(:shop_closed) { @audio_manager.close_shop }
    @event_bus.subscribe(:shop_purchase) do |data|
      show_message(data[:message], data[:success] ? :good : :warning)
      @audio_manager.play_effect(data[:success] ? :purchase_success : :purchase_fail)
    end
  end

  def show_message(text, color = :good)
    @message = text
    @notice_color = color
    @message_timer_ms = 2200
  end
end
