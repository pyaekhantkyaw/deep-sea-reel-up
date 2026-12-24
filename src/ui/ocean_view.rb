# frozen_string_literal: true

require_relative 'pixel_art'

module DeepSea
  # Drawing and hit regions live together. A mouse click dispatches the
  # very same action as its keyboard shortcut in GameWindow.
  class OceanView
    INK = PixelArt::INK
    CREAM = PixelArt::CREAM
    GOLD = PixelArt::GOLD
    MINT = PixelArt::AQUA
    WHITE = 0xfff5ffff
    PALE = 0xffb5d8ec
    RED = 0xffff927d
    BLUE = 0xff15335a
    EDGE = 0xff37668a
    PANEL = 0xff0b2140
    MUTED = 0xff99bad3
    TONES = { good: MINT, warning: RED, gold: GOLD }.freeze
    DETAILS = {
      rod: ['Fishing rod', 'Cast and reel faster'],
      lure: ['Lure', 'Catch more super fish'],
      boat: ['Boat paint', 'Change your hull colour']
    }.freeze

    def initialize
      @art = PixelArt.new
      @fonts = {}
      @actions = []
    end

    def clear_actions
      @actions.clear
    end

    def action_at(x, y)
      hit = @actions.reverse_each.find { |left, top, w, h, _| inside?(x, y, left, top, w, h) }
      hit && hit.last
    end

    def draw(game)
      @game = game
      @mx = game.mouse_x
      @my = game.mouse_y
      @time = Gosu.milliseconds / 1000.0
      clear_actions

      if game.screen == :title || (game.screen == :guide && game.back_screen == :title)
        draw_title
      else
        draw_sea
      end
      return if %i[playing title].include?(game.screen)

      clear_actions
      box(0, 0, 800, 600, 0xb0030d23, 25)
      case game.screen
      when :shop then draw_shop
      when :guide then draw_guide
      when :paused then draw_pause
      when :confirm then draw_confirmation
      when :results then draw_results
      end
    end

    private

    def inside?(x, y, left, top, w, h)
      x >= left && x < left + w && y >= top && y < top + h
    end

    def target(x, y, w, h, action)
      @actions << [x, y, w, h, action]
      inside?(@mx, @my, x, y, w, h)
    end

    def box(x, y, w, h, color, z = 30)
      Gosu.draw_rect(x.round, y.round, w.round, h.round, color, z) if w > 0 && h > 0
    end

    def tile(x, y, w, h, color, z = 30, cut = 4)
      box(x + cut, y, w - 2 * cut, h, color, z)
      box(x, y + cut, w, h - 2 * cut, color, z)
    end

    def font(size, bold = true)
      @fonts[[size, bold]] ||= Gosu::Font.new(size, bold: bold)
    end

    # All text alignment is based on the font the host OS actually loads.
    def text(str, x, y, size = 18, color = WHITE, align: :left, z: 38, max: nil, bold: true)
      str = str.to_s
      f = font(size, bold)
      width = f.text_width(str)
      scale = max && width > max ? max.to_f / width : 1.0
      x -= width * scale / 2 if align == :center
      x -= width * scale if align == :right
      f.draw_text(str, x.round, y.round, z, scale, 1, color)
    end

    def center(str, y, size = 18, color = WHITE, **opts)
      text(str, 400, y, size, color, align: :center, **opts)
    end

    def panel(x, y, w, h)
      tile(x, y + 7, w, h, 0xff020d20, 26, 10)
      tile(x, y, w, h, 0xff4b8ba9, 27, 10)
      tile(x + 3, y + 3, w - 6, h - 6, PANEL, 28, 8)
      box(x + 14, y, w - 28, 3, 0xff74c8cc, 29)
    end

    def button(x, y, w, h, action, key, label, primary: false)
      hover = target(x, y, w, h, action)
      y -= 2 if hover
      base = primary ? 0xffbd622b : 0xff081631
      color = primary ? (hover ? 0xffffe992 : GOLD) : (hover ? 0xff235d80 : BLUE)
      tile(x - 3, y - 3, w + 6, h + 10, INK, 31, 6)
      tile(x, y + 4, w, h, base, 32)
      tile(x, y, w, h, color, 33)
      box(x + 5, y, w - 10, 3, primary ? 0xffffe9a4 : EDGE, 34)
      key_w = (font(16).text_width(key) + 18).ceil
      tile(x + 10, y + (h - 26) / 2, key_w, 26, INK, 34, 3)
      text(key, x + 10 + key_w / 2, y + h / 2 - 8, 16, primary ? GOLD : MINT, align: :center)
      sz = primary ? 23 : 19
      text(label, x + (w + key_w + 8) / 2, y + (h - sz) / 2, sz, primary ? INK : WHITE,
           align: :center, max: w - key_w - 29)
    end

    def hint(x, y, w, action, key, label)
      hover = target(x, y, w, 30, action)
      key_w = font(15).text_width(key).ceil + 14
      width = key_w + 7 + font(17).text_width(label)
      start = x + (w - width) / 2
      tile(start, y + 4, key_w, 22, hover ? GOLD : 0xff255079, 32, 3)
      text(key, start + key_w / 2, y + 8, 15, hover ? INK : CREAM, align: :center)
      text(label, start + key_w + 7, y + 7, 17, hover ? GOLD : PALE)
    end

    def music_label
      @game.audio_manager.muted? ? 'Music off' : 'Music on'
    end

    def draw_title
      @art.scenes[:title].draw(0, 0, 0, 2, 2)
      sea_life(300, @time)
      @art.logo
      sparkle(121, 90, 4)
      sparkle(672, 80, 3)
      sparkle(145, 156, 2)
      @art.cutter(400, 301 + Math.sin(@time * 2) * 2, 1, 2.3)
      fish = %i[small_fish medium_fish rare_fish super_fish]
      fish.each_with_index do |type, i|
        side = i.odd? ? 1 : -1
        cx = 400 + side * (273 + 50 * Math.sin(@time * 0.5 + i * 2))
        cy = 366 + i * 40 + 8 * Math.sin(@time * 1.8 + i)
        @art.icon(type, cx, cy, i == 3 ? 4 : 3, 5, flip: side.positive?, tuck: ((@time * 5).floor + i).odd?)
      end
      return unless @game.screen == :title

      center("Catch fish, dodge bombs and reach #{ProgressionManager::VICTORY_XP} XP.", 329, 20, WHITE)
      button(245, 378, 310, 58, :start, 'SPACE', 'START FISHING', primary: true)
      button(277, 459, 246, 46, :guide, 'H', 'How to play')
      hint(258, 536, 142, :music, 'M', music_label)
      hint(400, 536, 142, :quit, 'ESC', 'Quit')
    end

    def sparkle(x, y, size)
      s = size + (Math.sin(@time * 4 + x) * 1.2).round
      box(x - s / 2, y - 2 * s, s, s * 5, CREAM, 8)
      box(x - 2 * s, y - s / 2, s * 5, s, CREAM, 8)
    end

    # Decorative motion has its own clock so it cannot move a collision box.
    def sea_life(surface, t)
      22.times do |i|
        x = (i * 143 + t * 11) % 815 - 12
        y = surface - 9 + (i * 19) % 15
        box(x, y, 3 + i % 11, 2, 0x91b4fafb, 2)
      end
      25.times do |i|
        x = (i * 193 + 22) % 800 + 5 * Math.sin(i + 1.5 * t)
        y = 590 - (i * 127 + t * (9 + i % 6)) % (580 - surface)
        size = i.even? ? 2 : 4
        box(x, y, size, size, 0x3881f8ff, 2)
        box(x, y, 2, 2, 0x8981f8ff, 2)
      end
      3.times do |i|
        x = (t * 15 + 186 - i * 23) % 900 - 35
        y = surface - (surface == 300 ? 61 : 51) + 8 * (i % 2) + 3 * Math.sin(t * 2 + i)
        box(x, y, 4, 2, INK, 3)
        box(x + 4, y + 2, 4, 2, INK, 3)
        box(x + 8, y, 4, 2, INK, 3)
      end
    end

    def draw_sea
      day = @game.day_night_cycle.day?
      @art.scenes[day ? :day : :night].draw(0, 0, 0, 2, 2)
      t = @game.trip_ms / 1000.0
      sea_life(160, t)
      @art.cutter(400, 160 + Math.sin(t * 2) * 2, @game.player.boat_style_level)
      @game.spawn_manager.row_definitions.each_with_index do |row, i|
        y = row[:top]
        box(0, y, 800, 2, 0x2aaae5ff, 3)
        tile(11, y + 5, 108, 21, 0x99021d3c, 3, 3)
        text("0#{i + 1}   #{row[:name]}", 19, y + 8, 15, 0xffc5f0f8, z: 4, max: 94)
      end
      @game.spawn_manager.each_item { |item| draw_item(item) }
      draw_line
      draw_splash
      draw_hud
      return unless @game.screen == :playing

      target(0, 72, 800, 490, :cast)
      draw_notice if @game.message
      draw_footer
    end

    def draw_item(item, z = 6)
      @art.item(item, @game.trip_ms / 1000.0, z)
      if item.type == :super_fish && z == 6
        sparkle(item.x + 8, item.y - 2, 2)
      end
    end

    def draw_splash
      return unless @game.splash_at

      t = (@game.trip_ms - @game.splash_at) / 430.0
      return unless t.between?(0.0, 1.0)

      # Each droplet launches from the waterline and falls back under gravity.
      [-1, 1].each do |dir|
        [22, 33, 44].each_with_index do |speed, i|
          x = 400 + dir * (10 + t * speed)
          y = 161 - (1.0 - t) * t * (42 + 13 * i)
          box(x, y, 4, 4, i.odd? ? MINT : WHITE, 11)
        end
      end
    end

    def draw_line
      line = @game.fishing_line
      x = line.hook_x
      y = line.hook_y.round
      box(x, 157, 2, y - 156, 0xffd9ffff, 11)
      if line.caught_item
        draw_item(line.caught_item, 12)
      else
        @art.icon(:hook, x, y + 4, 1.5, 12)
      end
      return if line.idle?
      box(x - 8, 158, 18, 2, WHITE, 9)
      box(x - 15, 161, 7, 2, MINT, 9)
      box(x + 11, 161, 4, 2, MINT, 9)
    end

    def draw_hud
      p = @game.player
      box(0, 0, 800, 68, INK, 13)
      box(0, 66, 800, 2, EDGE, 14)
      @art.icon(:heart, 26, 22, 2, 15)
      text("#{p.health} HP", 45, 11, 20, WHITE, z: 16)
      box(16, 43, 108, 9, 0xff304468, 15)
      box(16, 43, 108.0 * p.health / Player::MAX_HEALTH, 9, 0xffff6571, 16)
      text("ROUND #{@game.round_number} / #{ProgressionManager::VICTORY_ROUND}", 151, 11, 18, MINT, z: 16, max: 106)
      text("#{p.xp} / #{ProgressionManager::VICTORY_XP} XP", 386, 11, 18, WHITE, align: :right, z: 16, max: 121)
      box(151, 43, 235, 9, 0xff304468, 15)
      goal = ProgressionManager::VICTORY_XP
      box(151, 43, 235.0 * [p.xp, goal].min / goal, 9, MINT, 16)
      ProgressionManager::ROUND_THRESHOLDS.values.each do |xp|
        box(151 + 235.0 * xp / goal, 43, 2, 9, INK, 17)
      end
      text('SCORE', 458, 8, 15, PALE, align: :center, z: 16)
      text(p.score.to_s, 458, 28, 26, CREAM, align: :center, z: 16, max: 100)
      @art.icon(:coin, 544, 32, 2, 15)
      text(p.coins.to_s, 562, 21, 22, GOLD, z: 16, max: 52)
      @art.icon(:diamond, 639, 32, 2, 15)
      text(p.diamonds.to_s, 660, 21, 22, MINT, z: 16, max: 40)
      box(706, 12, 2, 40, 0xff244369, 16)
      text(@game.day_night_cycle.phase_name, 753, 8, 16, GOLD, align: :center, z: 16)
      text(clock, 753, 30, 20, WHITE, align: :center, z: 16, max: 78)
    end

    def clock
      seconds = @game.trip_ms / 1000
      format('%02d:%02d', seconds / 60, seconds % 60)
    end

    def draw_notice
      w = [font(18).text_width(@game.message).ceil + 34, 350].min
      tile(788 - w, 176, w, 33, 0xf3071935, 16)
      text(@game.message, 788 - w / 2, 183, 18, TONES.fetch(@game.notice_color),
           align: :center, max: w - 20, z: 17)
    end

    def draw_footer
      box(0, 566, 800, 34, INK, 10)
      # Key groups leave the middle clear for the hook at maximum depth.
      hint(4, 568, 163, :cast, 'SPACE', 'Cast')
      hint(167, 568, 113, :shop, 'S', 'Shop')
      hint(280, 568, 113, :guide, 'H', 'Help')
      hint(414, 568, 159, :pause, 'P', 'Pause')
      hint(573, 568, 223, :music, 'M', music_label)
    end

    def draw_shop
      panel(66, 54, 668, 492)
      @art.word('TACKLE SHOP', 400, 83, 4)
      p = @game.player
      @art.icon(:coin, 280, 143, 2, 35)
      text("#{p.coins} #{p.coins == 1 ? 'coin' : 'coins'}", 301, 133, 20, GOLD, max: 105)
      @art.icon(:diamond, 431, 143, 2, 35)
      text("#{p.diamonds} #{p.diamonds == 1 ? 'diamond' : 'diamonds'}", 453, 133, 20, MINT, max: 127)
      DETAILS.each_key.with_index { |type, i| shop_row(type, i) }
      if @game.message
        center(@game.message, 422, 19, TONES.fetch(@game.notice_color), max: 580)
      else
        center('Select an upgrade or use keys 1 to 3. Fishing is paused.', 422, 18, PALE)
      end
      button(266, 465, 268, 47, :back, 'S', 'Back to sea', primary: true)
      hint(546, 474, 150, :music, 'M', music_label)
    end

    def shop_row(type, i)
      player = @game.player
      level = @game.shop.level_for(player, type)
      cost = @game.shop.next_cost(player, type)
      currency = @game.shop.currency_for(type)
      affordable = cost && player.public_send(currency) >= cost
      y = 173 + i * 82
      hover = target(94, y, 612, 73, type)
      tile(94, y, 612, 73, hover ? EDGE : BLUE, 31)
      tile(107, y + 21, 30, 30, INK, 32)
      text(i + 1, 122, y + 26, 20, WHITE, align: :center)
      if type == :boat
        @art.cutter(180, y + 55, [level + 1, 3].min, 1.2, 34)
      else
        @art.icon(type, 180, y + 36, 3, 34)
      end
      label, info = DETAILS.fetch(type)
      text(label, 222, y + 11, 22, WHITE)
      text("LV #{level}", 376, y + 14, 16, MINT)
      if cost
        case type
        when :rod
          speeds = FishingLine::ROD_SPEED_MULTIPLIERS
          current = (speeds.fetch(level) * 100).round
          upgraded = (speeds.fetch(level + 1) * 100).round
          info = "Rod speed   #{current}% to #{upgraded}%"
        when :lure
          chances = CatchResolver::SUPER_FISH_CHANCES
          current = (chances.fetch(level) * 100).round
          upgraded = (chances.fetch(level + 1) * 100).round
          info = "Super fish   #{current}% to #{upgraded}%"
        when :boat
          info = level == 1 ? 'Teal hull   /   Cosmetic' : 'Gold hull   /   Cosmetic'
        end
      end
      text(info, 222, y + 40, 17, PALE, max: 273)
      tile(514, y + 15, 172, 43, affordable ? GOLD : INK, 33)
      price = if cost
                unit = cost == 1 ? currency.to_s.delete_suffix('s') : currency.to_s
                "#{cost} #{unit}"
              else
                'MAX LEVEL'
              end
      text(price, 600, y + 26, 20, affordable ? INK : (cost ? MUTED : MINT), align: :center)
    end

    def draw_guide
      panel(49, 32, 702, 530)
      @art.word('HOW TO PLAY', 400, 60, 4)
      center("Reach Round #{ProgressionManager::VICTORY_ROUND} at #{ProgressionManager::VICTORY_XP} XP to win.", 109, 22, GOLD)
      center('Press SPACE or click to cast straight down. The first item reels in automatically.', 146, 18, WHITE)
      center('Aim for a gap to reach deeper fish. Avoid bombs and trash.', 170, 18, PALE)

      # Use the same fish rewards and round thresholds as the simulation.
      CatchResolver::FISH_REWARDS.each_with_index do |(key, reward), i|
        gains = ["+#{reward[:xp]} XP"]
        gains << "+#{reward[:health]} HP" if reward[:health].positive?
        gains << "+#{reward[:coins]} coins" if reward[:coins].positive?
        guide_item(74, 365, i, key, reward[:label], gains.join('   '), MINT)
      end
      guide_item(451, 275, 0, :coin, 'Coin', '+1 coin', MINT)
      guide_item(451, 275, 1, :diamond, 'Diamond', '+1 diamond, +3 coins', MINT)
      guide_item(451, 275, 2, :trash, 'Trash', '-4 XP', RED)
      guide_item(451, 275, 3, :bomb, 'Bomb', '-20 XP, -15 HP', RED)
      rounds = ProgressionManager::ROUND_THRESHOLDS.map { |round, xp| "Round #{round} at #{xp} XP" }
      center(rounds.join('     /     '), 395, 18, GOLD, max: 638)
      center('Find diamonds in the Deep Sea and Abyss to upgrade your boat paint.', 422, 18, MINT, max: 638)
      center('Press S to upgrade your rod or lure. A better lure helps land super fish.', 447, 18, WHITE, max: 638)
      button(280, 482, 240, 47, :back, 'ESC', 'Back', primary: true)
    end

    def guide_item(x, width, index, key, title, effect, color)
      y = 211 + index * 45
      tile(x, y, width, 40, BLUE, 31, 3)
      @art.icon(key, x + 26, y + 20, 2, 33)
      text(title, x + 52, y + 11, 18)
      available = width - 78 - font(18).text_width(title)
      text(effect, x + width - 12, y + 11, 17, color, align: :right, max: available)
    end

    def draw_pause
      panel(164, 107, 472, 388)
      @art.word('PAUSED', 400, 143, 5)
      center("Round #{@game.round_number}    /    #{@game.player.xp} XP    /    #{clock}", 201, 19, MINT)
      button(249, 247, 302, 50, :resume, 'P', 'Resume', primary: true)
      button(249, 317, 302, 45, :guide, 'H', 'How to play')
      button(249, 382, 302, 45, :confirm_leave, 'Q', 'End trip')
      hint(323, 446, 154, :music, 'M', music_label)
    end

    def draw_confirmation
      panel(129, 177, 542, 242)
      @art.word('END TRIP', 400, 212, 4, GOLD)
      center('Returning to the title will discard this trip.', 265, 20, WHITE)
      button(159, 330, 229, 47, :cancel, 'ESC', 'Keep playing', primary: true)
      button(411, 330, 229, 47, :title, 'Q', 'End trip')
    end

    def draw_results
      panel(95, 71, 610, 458)
      p = @game.player
      @art.word(@game.victory ? 'VICTORY!' : 'GAME OVER', 400, 110, 5, @game.victory ? GOLD : RED)
      if @game.victory
        @art.icon(:star, 216, 126, 3, 34)
        @art.icon(:star, 584, 126, 3, 34)
      end
      center(@game.victory ? "Round #{@game.round_number} reached! You mastered the sea!" : 'Your boat ran out of health.', 176, 21, WHITE)
      center('FINAL SCORE', 226, 16, PALE)
      center(p.score, 246, 47, CREAM)
      stats = [['FISH', @game.fish_count], ['CASTS', @game.casts], ['XP', p.xp], ['TIME', clock]]
      stats.each_with_index do |(label, value), i|
        x = 202 + i * 132
        tile(x - 61, 316, 122, 68, BLUE, 31)
        text(label, x, 327, 16, PALE, align: :center)
        text(value, x, 350, 23, MINT, align: :center)
      end
      center("Best score this session    #{@game.best_score}", 402, 18, PALE)
      button(154, 446, 252, 48, :start, 'R', 'Play again', primary: true)
      button(424, 446, 222, 48, :title, 'ESC', 'Main menu')
    end
  end
end
