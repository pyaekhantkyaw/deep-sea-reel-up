#target to store the values,  and make round changes 

class ProgressionManager 
  VICTORY_XP = 200 #original 1000 

  ROUND_THRESHOLDS = { 
    2 => 49,  #round2 begins after getting 249 
    3 => 99, # 499
    4 => 149   # 749 
  }.freeze   #fixed the concept 

  Event = Struct.new( 
    :type, :round_number, :message, 
    keyword_init: true 
  )

  attr_reader :round_number 

  def initialize 
    @round_number = 1 
    @victory = false 
  end 

  def update(xp)  #check the progess and uniform return type
    return [] if @victory 

    #victory takes priority over round changes.
    if xp >= VICTORY_XP 
      @victory  = true 

      return [ 
        Event.new(
          type: :victory, 
          round_number: @round_number, 
          message: "Congratulations, You have mastered the game! Thanks for playing. "
        )
      ]
    end 

    target_round = round_for_xp(xp)
    #Progression never moves backwards after an XP penalty. 
    if target_round > @round_number 
      @round_number = target_round

      return [
        Event.new(
          type: :round_changed,
          round_number: @round_number,
          message: "Round #{@round_number} unlocked!"
        )
      ]
    end

    [] #empty array cayse the caller can safely iterate over the return value with .each every frame without needing if events!=nil
  end 

  def victory?  #will tell whether player has completed the game 
    @victory 
  end 

  private 

  def round_for_xp(xp)
    if xp >= ROUND_THRESHOLDS[4]
      4
    elsif xp >= ROUND_THRESHOLDS[3]
      3
    elsif xp >= ROUND_THRESHOLDS[2]
      2 
    else 
      1 
    end 
  end 
end 
    
