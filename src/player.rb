class Player 
  MAX_HEALTH = 100  
  MAX_EQUIPMENT_LEVEL = 3

  attr_reader :health, :score, :xp, :coins, :diamonds, :lure_level, :rod_level, :boat_style_level   #accessing these to read only value 
  #attr_reader for the data integrity rule 
  def initialize 
    @health = MAX_HEALTH 
    @score = 0 
    @xp = 0 
    @coins = 0 
    @diamonds = 0 

    #later we will try to upgrade the lure and the rod level 1-4 
    @lure_level = 1 
    @rod_level = 1 
    @boat_style_level = 1 
  end 

  def add_xp(amount)
    @xp = [@xp + amount, 0].max   #validation for xp not to go down under 0 , and ADD XP
  end 

  def add_score(amount)
    @score = [@score + amount, 0].max  #vvalidation for score not be negative, add Score XP 
  end 

  def add_coins(amount)
    @coins += amount if amount.positive? #ensuring add coin only if amount > 0
  end 

  def add_diamonds(amount)
    @diamonds += amount if amount.positive?  #adds diamonds only if amount > 0 
  end 

  def spend_coins(amount) 
    return false if amount.negative? || @coins < amount 

    @coins -= amount 

    true 
  end 

  def spend_diamonds(amount) 
    return false if amount.negative? || @diamonds < amount 

    @diamonds -= amount 
    true 
  end 

  def heal(amount)
    @health = [@health + amount, MAX_HEALTH].min #cannot exceed the max health while increasing health
  end 

  def take_damage(amount)
    @health = [@health - amount, 0].max  #to reduce health when hit by bomb 
  end   

  def game_over?
    @health.zero?  #if health was zero the game is over  
  end 

  # Upgrade lure and rod up to a maximum level of 3  (not include triggers)
  def upgrade_lure 
    return false if @lure_level >= MAX_EQUIPMENT_LEVEL 
    #return false so the shop will know the update was fail 
    @lure_level += 1 
    true
  end 

  def upgrade_rod 
    return false if @rod_level >= MAX_EQUIPMENT_LEVEL

    @rod_level += 1 
    true 
  end 

  def upgrade_boat_style 
    return false if @boat_style_level >= MAX_EQUIPMENT_LEVEL 

    @boat_style_level += 1 
    true 
  end 
end 

#player will start with 100 health, and begins with lure level 1 and rod level 1.