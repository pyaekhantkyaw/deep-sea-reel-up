require 'gosu'

class RowItem
  attr_accessor :type, :x, :y, :speed, :width, :height, :row_index, :movement_strategy 

  #we gonna use Style here to wrap up the apperance item settings 
  #to avoid lots of if or case statement 
  STYLES = {
    small_fish:  { 
      width: 34 , height: 16 , # 68x32
      color: Gosu::Color.rgb(245, 215, 65),
      label: "S" , shape: :fish,  #fish object setting
      text_color: Gosu::Color::BLACK 
    }, 
    medium_fish: { 
      width: 40, height: 18, #80 x 36 
      color: Gosu::Color.rgb(65, 215, 100), 
      label: "M", shape: :fish,  
      text_color: Gosu::Color::BLACK
    }, 
    rare_fish: { 
      width: 44, height: 20, 
      color: Gosu::Color.rgb(255, 145, 50), 
      label: "R", shape: :fish, 
      text_color: Gosu::Color::BLACK 
    }, 
    super_fish: { 
      width: 50, height: 22, 
      color: Gosu::Color.rgb(225, 100, 245), 
      label: "SR", shape: :fish, 
      text_color: Gosu::Color::WHITE
    }, 
    trash: { 
      width: 30, height: 22,
      color: Gosu::Color.rgb(150, 155, 165), 
      label: "T", shape: :trash, 
      text_color: Gosu::Color::WHITE
    }, 
    bomb: { 
      width: 24, height: 24, 
      color: Gosu::Color::BLACK,
      label: "!", shape: :bomb, 
      text_color: Gosu::Color::WHITE
    }, 
    coin: {
      width: 22, height: 22, 
      color: Gosu::Color.rgb(255, 205, 45), 
      label: "$", shape: :coin, 
      text_color: Gosu::Color::BLACK 
    }, 
    diamond: {
      width: 24, height: 24, 
      color: Gosu::Color.rgb(75, 240, 245), 
      label: "", 
      shape: :diamond, 
      text_color: Gosu::Color::WHITE
    }
  }.freeze   #make sure the object is read-only and no changing back

  def initialize(type:, x:, y:, speed:, width:, height:, row_index:, movement_strategy:)
    @type = type
    @x = x
    @y = y
    @speed = speed
    @width = width
    @height = height
    @row_index = row_index
    @movement_strategy = movement_strategy
  end

  def self.style_for(type) 
    STYLES.fetch(type)   #fetch for safetly purpose & error avoid 
    #.fetch will retrieve the value by key from the hash, if it does not exist, it will raise a KeyError, which is safer than returning nil.
  end 

  def move(frame_scale) # moving object x axis across screen 
    #@x += @speed * frame_scale 
    movement_strategy.update(self, frame_scale)  #movement will be determined by the movement_strategy file
  end 

  def off_screen?(screen_width) # object off the screen 
    @x >= screen_width 
  end 

  def draw(font) 
    style = self.class.style_for(@type)

    case style[:shape]  # acess shape from style 
    when :fish 
      draw_fish(style)
    when :trash 
      draw_trash(style)
    when :bomb
      draw_bomb(style)
    when :coin 
      draw_coin(style)
    when :diamond 
      draw_diamond(style)
    end 

    draw_label(font, style)
  end 

  private  # to hides below func from other class: preventing others class to come and use this 

  def draw_fish(style)
    mid_y = y + height / 2.0
    color = style[:color]
    
    # Tail: Flared at the back, tapering into the body
    Gosu.draw_triangle(
      x, y + 2, color,
      x, y + height - 2, color,
      x + width * 0.3, mid_y, color,
      5
    )

    # Body Top Half: Smooth aerodynamic curve
    Gosu.draw_triangle(
      x + width * 0.2, mid_y, color,
      x + width * 0.5, y, color,
      x + width, mid_y, color,
      5
    )

    # Body Bottom Half: Smooth aerodynamic curve
    Gosu.draw_triangle(
      x + width * 0.2, mid_y, color,
      x + width * 0.5, y + height, color,
      x + width, mid_y, color,
      5
    )

    # Eye: A tiny white square near the nose of the fish
    eye_size = [height * 0.15, 2].max
    Gosu.draw_rect(
      x + width - (width * 0.25), 
      y + height * 0.25, 
      eye_size, eye_size, 
      Gosu::Color::WHITE, 
      6
    )
  end

  def draw_trash(style)
    color = style[:color]

    # Trash Can Body: Tapered shape (wider at the top, narrower at the bottom)
    Gosu.draw_quad(
      x + 4, y + 6, color,
      x + width - 4, y + 6, color,
      x + 8, y + height, color,
      x + width - 8, y + height, color,
      5
    )

    # Trash Can Lid Brim: Flat and wide
    Gosu.draw_rect(
      x + 2, y + 3,
      width - 4, 3,
      Gosu::Color::WHITE, 6
    )

    # Trash Can Lid Handle: Small grip centered on top
    handle_width = width * 0.3
    Gosu.draw_rect(
      x + (width - handle_width) / 2.0, y,
      handle_width, 3,
      Gosu::Color::WHITE, 6
    )
  end

  def draw_bomb(style)
    color = style[:color]
    cx = x + width / 2.0
    cy = y + height / 2.0
    radius = [width, height].min / 2.0

    # Bomb body
    draw_disc(cx, cy, radius, color, 5)

    # Fuse Base (Small grey rectangle at the top)
    fuse_w = width * 0.25
    fuse_h = height * 0.15
    Gosu.draw_rect(
      cx - fuse_w / 2.0, y, 
      fuse_w, fuse_h, 
      Gosu::Color.rgb(120, 120, 120), 
      5
    )

    # Spark / Lit fuse tip
    Gosu.draw_rect(
      cx - 2, y - 2, 
      4, 4, 
      Gosu::Color.rgb(255, 160, 0), 
      5
    )

    # Specular Highlight (Makes the bomb look like a shiny 3D sphere)
    highlight_color = Gosu::Color.argb(100, 255, 255, 255)
    draw_disc(cx - radius * 0.3, cy - radius * 0.3, radius * 0.25, highlight_color, 6)
  end

  def draw_coin(style)
    cx = x + width / 2.0
    cy = y + height / 2.0
    radius = [width, height].min / 2.0 - 1

    # Outer darker rim to create depth
    dark_gold = Gosu::Color.rgb(200, 150, 0)
    draw_disc(cx, cy, radius, dark_gold, 5)

    # Inner bright face
    draw_disc(cx, cy, radius * 0.7, style[:color], 6)
  end

  def draw_diamond(style)
    color = style[:color]
    
    # Diamond coordinates
    top_y = y + 2
    mid_y = y + height * 0.4
    bot_y = y + height - 2
    
    left_x = x + 2
    right_x = x + width - 2
    mid_x = x + width / 2.0
    
    flat_left = x + width * 0.25
    flat_right = x + width * 0.75

    # Top Facet (Gleaming white/light blue blending into the main color)
    Gosu.draw_quad(
      flat_left, top_y, Gosu::Color::WHITE,
      flat_right, top_y, Gosu::Color::WHITE,
      left_x, mid_y, color,
      right_x, mid_y, color,
      5
    )

    # Bottom Point (Main color blending into a dark shaded bottom)
    dark_shade = Gosu::Color.rgb(20, 150, 200)
    Gosu.draw_triangle(
      left_x, mid_y, color,
      right_x, mid_y, color,
      mid_x, bot_y, dark_shade,
      5
    )
  end

  def draw_label(font, style)
    label = style[:label]
    return if label.nil? || label.empty?

    label_x = x + (width - font.text_width(label)) / 2.0
    label_y = y + (height - font.height) / 2.0

    # Drop shadow for depth and readability
    shadow_color = Gosu::Color.argb(150, 0, 0, 0)
    font.draw_text(
      label,
      label_x + 1, label_y + 1,
      7, 1, 1, shadow_color
    )

    # Main text
    font.draw_text(
      label,
      label_x, label_y,
      7, 1, 1, style[:text_color]
    )
  end

  # Draw a much smoother circle using Gosu triangles (increased to 32 segments).
  def draw_disc(cx, cy, radius, color, z)
    segments = 32 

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
end
# notes - fish, trash and bomb, coin, diamond and label and disc will be staying the same 
