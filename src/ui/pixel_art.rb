# frozen_string_literal: true

require 'gosu'

module DeepSea
  # Small, nearest-neighbour sprites and baked backgrounds. They are created
  # once per window. The art RNG never consumes a gameplay random number.
  class PixelArt
    INK = 0xff071c38
    CREAM = 0xfffff6d6
    GOLD = 0xffffc04a
    AQUA = 0xff47edda
    CORAL = 0xffff6759

    # Each mask uses the same outline and highlights, with separate palettes
    # for the fins, back, belly and markings of each species.
    FISH = {
      small_fish: [0xffe96937, 0xffffaf28, 0xffffde55, 0xfffe8833],
      medium_fish: [0xff087a84, 0xff1bc694, 0xff70f7bf, 0xff109b89],
      rare_fish: [0xffc73353, 0xfffd5540, 0xffffa044, 0xfffff5cc],
      super_fish: [0xff6935ae, 0xffad60fd, 0xfff697ff, 0xff70f4ff]
    }.freeze

    MASKS = {
      fish: %w[
        .......####......
        ......#fffb##....
        #...##ttmtmtt##..
        #t##tbmbmbbbwww#.
        #bbbtbmbmbbw#kw#.
        #ffbbbmmbbbwkkww#
        #f##fbbbbbbwwwb#.
        #...##fwwwwww##..
        ......#ffb###....
        .......###.......
      ],
      bomb: %w[
        ..........y..
        ........oyoyo
        ......###.r..
        .....#g#.....
        ...##hhh##...
        ..#hwwwggg#..
        .#hwghhgggg#.
        .#hgggwwggg#.
        .#ggggwwggk#.
        .#gggggggkk#.
        ..#gggwwkk#..
        ...##kkk##...
        .....###.....
      ],
      trash: %w[
        ....####....
        ....#hh#....
        .##########.
        #wwwwwwwwwh#
        .##########.
        .#hghhghhh#.
        .#hghhghgh#.
        .#hghhghgh#.
        ..#ghhghg#..
        ..#ghhghg#..
        ..#gggggg#..
        ...######...
      ],
      coin: %w[
        ...#####...
        ..#yyyyy#..
        .#ywwwyyo#.
        #ywoooooyo#
        #ywooyoojo#
        #yyooyoojo#
        #yyooyoojo#
        #oyoooooyo#
        .#oyyyyyo#.
        ..#ooooo#..
        ...#####...
      ],
      diamond: %w[
        ...########...
        ..#wwcwwcaa#..
        .#wwcwwwwcaa#.
        #ccwwccccwcaa#
        #wwcccccccaaa#
        .#acwccccaad#.
        ..#acwccaad#..
        ...#acwcaad#..
        ....#acaad#...
        .....#cad#....
        ......#d#.....
        ......##......
      ],
      heart: %w[
        .###...###.
        #ppp#.#ppp#
        #pwwpppppr#
        #pwppppprr#
        #pppppprrr#
        .#pppprrr#.
        ..#pprrr#..
        ...#rrr#...
        ....#r#....
        .....#.....
      ],
      rod: %w[
        ............###.
        ...........#w#d#
        ..........#w#.d.
        .........#w#..d.
        ........#y#...d.
        .......#y#....d.
        ......#y#.....w.
        .....#y#.....#w#
        ....#o#.....#cw#
        ...#o###....###.
        ..#o#wwc#.......
        .#o##cad#.......
        #j#..###........
        .#..............
      ],
      lure: %w[
        ..........#.....
        .......###w##...
        ......#ppp#wp#..
        .....#pppprrp#..
        ....#wwwwwwrr#..
        ...#wwwwwwrr#...
        .##yyyyyyy##....
        #ooyyyyyy#......
        .#oooo###.......
        ..###w..........
        .....w.....w....
        .....w....ww....
        ......wwwww.....
      ],
      hook: %w[
        ....###.
        ....#w#.
        ....#w#.
        .#..#w#.
        #w#.#w#.
        #w###w#.
        .#www#..
        ..###...
      ],
      star: %w[
        ....##....
        ....yy....
        ...#yy#...
        ###yyyy###
        #wwwwyyyy#
        .#yyyyoo#.
        ..#yooo#..
        ..#yooy#..
        .#yo##oy#.
        .##....##.
      ]
    }.freeze

    COLORS = {
      '#' => INK, 'k' => 0xff09152d, 'w' => 0xfffff8e9, 'g' => 0xff384863,
      'h' => 0xff899db1, 'c' => 0xff80fffa, 'a' => 0xff2ccee3, 'd' => 0xff267cbe,
      'y' => 0xffffe26a, 'o' => 0xffffa42d, 'j' => 0xffda6d25,
      'r' => 0xffcf3454, 'p' => 0xffff5867
    }.freeze

    # Seven rows of five bits for each letter in the title and display text.
    GLYPHS = {
      'A'=>[14,17,17,31,17,17,17], 'B'=>[30,17,17,30,17,17,30],
      'C'=>[15,16,16,16,16,16,15], 'D'=>[30,17,17,17,17,17,30],
      'E'=>[31,16,16,30,16,16,31], 'F'=>[31,16,16,30,16,16,16],
      'G'=>[15,16,16,23,17,17,15], 'H'=>[17,17,17,31,17,17,17],
      'I'=>[31,4,4,4,4,4,31], 'J'=>[7,2,2,2,2,18,12],
      'K'=>[17,18,20,24,20,18,17], 'L'=>[16,16,16,16,16,16,31],
      'M'=>[17,27,21,21,17,17,17], 'N'=>[17,25,25,21,19,19,17],
      'O'=>[14,17,17,17,17,17,14], 'P'=>[30,17,17,30,16,16,16],
      'Q'=>[14,17,17,17,21,18,13], 'R'=>[30,17,17,30,20,18,17],
      'S'=>[15,16,16,14,1,1,30], 'T'=>[31,4,4,4,4,4,4],
      'U'=>[17,17,17,17,17,17,14], 'V'=>[17,17,17,17,17,10,4],
      'W'=>[17,17,17,21,21,21,10], 'X'=>[17,17,10,4,10,17,17],
      'Y'=>[17,17,10,4,4,4,4], 'Z'=>[31,1,2,4,8,16,31],
      '-'=>[0,0,0,31,0,0,0], ' '=>[0]*7, '!'=>[4,4,4,4,4,0,4]
    }.freeze

    attr_reader :scenes

    def initialize
      @sprites = {}
      @words = {}
      MASKS.each { |key, rows| @sprites[key] = sprite(rows, COLORS) unless key == :fish }
      @tail_frames = {}
      FISH.each do |key, palette|
        colors = COLORS.merge(%w[f b t m].zip(palette).to_h)
        mask = MASKS[:fish].map(&:dup)
        mask[0] = '......#.#.#......' if key == :super_fish
        mask[1] = '......#yyy###....' if key == :super_fish
        mask[1] = '......#######....' if key == :small_fish
        @sprites[key] = sprite(mask, colors)
        # Tuck the tail in on alternate beats without moving the body or eye.
        %w[... .## .#t .#b .#f .## ...].each_with_index do |tail, i|
          mask[i + 2][0, 3] = tail
        end
        @tail_frames[key] = sprite(mask, colors)
      end
      @boats = (1..3).map { |level| boat(level) }
      @scenes = {}
      %i[title day night].each { |phase| @scenes[phase] = landscape(phase) }
    end

    def icon(key, cx, cy, scale = 2, z = 6, flip: false, tuck: false)
      img = (tuck && @tail_frames[key]) || @sprites.fetch(key)
      sx = flip ? -scale : scale
      img.draw((cx - img.width * sx / 2.0).round, (cy - img.height * scale / 2.0).round, z, sx, scale)
    end

    def item(item, time, z)
      # Fit artwork to the same bounds used for swept hook collisions.
      tuck = ((time * 6).floor + item.row_index).odd?
      img = (tuck && @tail_frames[item.type]) || @sprites.fetch(item.type)
      img.draw(item.x.round, item.y.round, z, item.width.to_f / img.width, item.height.to_f / img.height)
    end

    def cutter(cx, bottom, level, scale = 2, z = 7)
      img = @boats.fetch(level - 1)
      img.draw((cx - img.width * scale / 2.0).round, (bottom - img.height * scale).round, z, scale, scale)
    end

    def word(text, cx, y, size, color = CREAM, z = 35)
      img = @words[text] ||= lettering(text)
      left = (cx - img.width * size / 2.0).round
      img.draw(left, y + size, z, size, size, INK)
      img.draw(left, y, z + 0.1, size, size, color)
    end

    def logo
      [['DEEP SEA', 36, 10, CREAM, 0xff75d9e5], ['REEL-UP', 126, 11, 0xffffe269, 0xfffc743f]].each do |text, y, s, top, bottom|
        img = @words[text] ||= lettering(text)
        x = (800 - img.width * s) / 2
        [-6, 0, 6].each do |dx|
          [-6, 0, 6, 12].each { |dy| img.draw(x + dx, y + dy, 8, s, s, INK) }
        end
        img.draw(x, y + 5, 9, s, s, bottom)
        img.draw(x, y, 10, s, s, top)
      end
    end

    private

    # Gosu 1.4.6 accepts retro: on Image.new but not on Image.from_blob.
    # Both Gosu 1.4 and 1.5 can read raw RGBA pixels through this interface.
    SpritePixels = Struct.new(:columns, :rows, :to_blob)
    private_constant :SpritePixels

    def sprite(rows, palette)
      width = rows.map(&:length).max
      blob = rows.map do |row|
        row.ljust(width, '.').each_char.map do |key|
          color = key == '.' ? 0 : palette.fetch(key)
          [((color << 8) & 0xffffffff) | (color >> 24)].pack('N')
        end.join
      end.join
      Gosu::Image.new(SpritePixels.new(width, rows.length, blob), retro: true)
    end

    def lettering(text)
      rows = 7.times.map do |y|
        text.chars.map do |ch|
          GLYPHS.fetch(ch)[y].to_s(2).rjust(5, '0').tr('01', '.w')
        end.join('.')
      end
      sprite(rows, 'w' => 0xffffffff)
    end

    def rect(x, y, w, h, c)
      Gosu.draw_rect(x.round, y.round, w.round, h.round, c, 0)
    end

    def gradient(y, bottom, a, b)
      Gosu.draw_quad(0, y, a, 400, y, a, 0, bottom, b, 400, bottom, b, 0)
    end

    def oval(cx, cy, rx, ry, color)
      (-ry..ry).each do |dy|
        w = (rx * Math.sqrt(1 - (dy.to_f / ry)**2)).round
        rect(cx - w, cy + dy, w * 2 + 1, 1, color)
      end
    end

    def boat(level)
      body, shade = [[0xffff483c, 0xffae263c], [0xff38dbd5, 0xff10779d],
                     [0xffffcb44, 0xffdf7528]].fetch(level - 1)
      Gosu.render(50, 32, retro: true) do
        # Mast, pennant and wheelhouse
        rect(19, 0, 1, 16, INK)
        rect(20, 1, 7, 3, CORAL)
        rect(27, 2, 2, 2, 0xffd6364e)
        rect(17, 7, 5, 4, INK)
        rect(18, 6, 3, 2, GOLD)
        rect(12, 10, 19, 12, INK)
        rect(13, 11, 17, 10, CREAM)
        rect(10, 9, 23, 3, INK)
        rect(11, 9, 21, 1, body)
        [14, 19, 24].each do |x|
          rect(x, 13, 4, 5, 0xff13425f)
          rect(x, 13, 3, 3, 0xff42bdd1)
          rect(x, 13, 1, 2, 0xffaff9ee)
        end
        rect(5, 17, 4, 7, INK)
        rect(6, 17, 2, 2, GOLD)
        rect(34, 16, 12, 1, INK)
        [34, 39, 45].each { |x| rect(x, 16, 1, 5, INK) }
        # Stepped bow and waterline
        11.times do |i|
          x = 1 + i / 2
          width = 48 - i - i / 2
          rect(x, i + 21, width, 1, INK)
          next if i.zero? || i == 10
          color = i <= 2 ? CREAM : (i <= 6 ? body : shade)
          rect(x + 1, i + 21, width - 2, 1, color)
        end
        rect(31, 20, 18, 2, INK)
        rect(32, 21, 16, 1, CREAM)
        [12, 26].each do |x|
          oval(x, 24, 3, 3, INK)
          rect(x - 1, 23, 3, 3, 0xff526581)
          rect(x, 24, 1, 1, INK)
        end
        rect(35, 24, 7, 1, CREAM)
      end
    end

    def landscape(phase)
      title = phase == :title
      night = phase == :night
      water = title ? 150 : 80
      horizon = water - (title ? 24 : 8)
      @rng = Random.new(81)
      Gosu.render(400, 300, retro: true) do
        sky(phase, horizon)
        shore(horizon, title, night)
        surface(horizon, water, title, night)
        ocean(water, title, night)
        reef(title, night)
      end
    end

    def sky(phase, h)
      title = phase == :title
      night = phase == :night
      colors = { title: [0xff6154aa, 0xffef7891, 0xffffce80],
                 day: [0xff1077b2, 0xff5dd7e7, 0xffffe9ad],
                 night: [0xff111e52, 0xff333588, 0xff905da7] }.fetch(phase)
      mid = title ? 70 : 49
      gradient(0, mid, colors[0], colors[1])
      gradient(mid, h, colors[1], colors[2])
      if night
        56.times { rect(@rng.rand(400), @rng.rand(33..65), 1, 1, CREAM) }
      end
      sun_x = title ? 315 : 304
      r = title ? 26 : 11
      oval(sun_x, h - r, r + 6, r + 6, 0x25fff2a1)
      oval(sun_x, h - r, r, r, night ? 0xffe5fcff : 0xfffff7c2)
      oval(sun_x + 4, h - r - 3, 9, 9, 0xff56519a) if night
      15.times do
        x = @rng.rand(410) - 10
        y = @rng.rand((title ? 4 : 35)..(h - 1))
        w = @rng.rand(7..31)
        rect(x - w, y, w * 2, 1, 0x70ffeed7)
        rect(x - w / 2, y - 2, w, 2, 0x33ffeed7)
      end
      [0, 1, 2].each do |i|
        col = [0xff7c679a, 0xff52578c, 0xff304078][i]
        col = [0xff67b9c5, 0xff3994aa, 0xff166587][i] unless title || night
        col = [0xff595599, 0xff3a437a, 0xff1d305e][i] if night
        400.times do |x|
          n = Math.sin(x * 0.045 + 4 * i) * 4 + Math.cos(x * 0.101 + i) * 2
          n += (x - 203).abs * 0.084 - 5 * i + @rng.rand(2)
          n *= title ? 1.32 : 0.74
          rect(x, h - n.round, 1, n.round, col) if n >= 1
        end
      end
    end

    def shore(h, title, night)
      dark = night ? 0xff14244e : 0xff162e54
      trees = title ? 0xff334572 : 0xff17707b
      trees = dark if night
      [0, 1].each do |side|
        extent = side.zero? ? 77 : 58
        extent.times do |j|
          x = side.zero? ? j : 399 - j
          size = ((extent - j) * (title ? 0.23 : 0.14) + Math.sin(j * 0.25) + 1).round
          rect(x, h - size, 1, size + 1, dark)
          next unless @rng.rand(6).zero?
          height = @rng.rand(3..(title ? 18 : 9))
          height.times do |k|
            w = (k * 0.22).floor
            rect(x - w, h - size - height + k, 2 * w + 1, 1, trees)
          end
        end
      end
      # A tiny working lighthouse above the headland.
      x = 45
      base = h - (title ? 6 : 3)
      b = title ? 2 : 1
      12.times do |i|
        width = i < 6 ? 3 * b : 2 * b
        c = (i / 3).even? ? CREAM : CORAL
        rect(x - width - 1, base - (i + 1) * b, width * 2 + 2, b, dark)
        rect(x - width, base - (i + 1) * b, width * 2, b, c)
      end
      rect(x - b * 4, base - 13 * b, 8 * b, b, dark)
      rect(x - b * 3, base - 17 * b, 6 * b, 4 * b, dark)
      rect(x - b * 2, base - 16 * b, 4 * b, 3 * b, GOLD)
      rect(x - b, base - 16 * b, 2 * b, 3 * b, CREAM)
      4.times { |i| rect(x - (4 - i) * b, base - (18 + i) * b, (8 - i * 2) * b, b, dark) }
    end

    def surface(horizon, water, title, night)
      gradient(horizon, water, night ? 0xff655893 : 0xff4fa4b7, 0xff0f6786)
      124.times do
        x = @rng.rand(400)
        y = @rng.rand(horizon...water)
        c = (x - (title ? 315 : 304)).abs < @rng.rand(10..32) ? 0xddffeb99 : 0x55c7fffd
        rect(x, y, @rng.rand(1..13), 1, c)
      end
      rect(0, water - 1, 400, 2, night ? 0xff647cb5 : 0xff9cfff4)
    end

    def ocean(water, title, night)
      colors = if night
                 [0xff165b83, 0xff143c64, 0xff14244c, 0xff11173a, 0xff070e25]
               else
                 [0xff109fad, 0xff106d96, 0xff0d4374, 0xff11285c, 0xff081730]
               end
      ys = title ? [151, 184, 220, 255, 300] : [81, 145, 195, 245, 300]
      4.times { |i| gradient(ys[i], ys[i + 1], colors[i], colors[i + 1]) }
      16.times do
        x = @rng.rand(490)
        w = @rng.rand(3..25)
        off = @rng.rand(32..82)
        c = night ? 0x0878c9fa : 0x1492fff9
        Gosu.draw_quad(x, water, c, x + w, water, c, x - off, 273, 0x0080dcff,
                       x + w * 2 - off, 273, 0x0080dcff, 0)
      end
      165.times { rect(@rng.rand(400), @rng.rand(water..298), 1, 1, 0x4063cded) }
      75.times do
        x = @rng.rand(400)
        y = water + @rng.rand(1..8)
        rect(x, y, @rng.rand(1..15), 1, 0x4165ece9)
      end
    end

    def reef(title, night)
      floor = title ? 300 : 291
      2.times do |layer|
        color = layer.zero? ? 0xff0b2344 : 0xff07152e
        400.times do |x|
          height = (Math.cos(x * 0.041 + layer) * 3 + Math.sin(x * 0.13) * 2 +
                    ((x - 200).abs / 200.0)**5 * (title ? 37 : 12) + 7 - 5 * layer).round
          rect(x, floor - height, 1, 12 + height, color)
          next unless @rng.rand(12).zero? && (x - 200).abs > 100
          3.times do |stem|
            len = @rng.rand(6..(title ? 30 : 15))
            len.times do |j|
              shift = Math.sin(j * 0.36) * 1.4 + j * (stem - 1) * 0.34
              c = if layer.zero?
                    night ? 0xff173a59 : 0xff13526c
                  elsif x % 4 == 1
                    0xffa14469
                  else
                    0xff0e737c
                  end
              rect(x + shift, floor - height - j, 2, 1, c)
            end
          end
        end
      end
    end
  end
end
