
class CatchResolver      
  Result = Struct.new(
    :caught, :message, :game_over,
    keyword_init: true
  ) #to ensure a strict schema 

  #set-up the fixed price and chances 
  FISH_REWARDS = {
    small_fish: {
      xp: 2, score: 10, coins: 1, health: 1,
      label: "Small fish"
    },
    medium_fish: {
      xp: 10, score: 25, coins: 2, health: 2,
      label: "Medium fish"
    },
    rare_fish: {
      xp: 28, score: 60, coins: 3, health: 3,
      label: "Rare fish"
    },
    super_fish: {
      xp: 50, score: 100, coins: 5, health: 5,
      label: "Super fish"
    }
  }.freeze

  SUPER_FISH_CHANCES = {
    1 => 0.10,
    2 => 0.50,
    3 => 1.00
  }.freeze
 
  #set-up rules when caught trash and bomb ,  coins & diamonds , and fishes 
  def resolve(item, player, super_fish_checked: false)
    case item.type
    when :small_fish, :medium_fish, :rare_fish, :super_fish
      resolve_fish(item, player, super_fish_checked: super_fish_checked)

    when :trash
      player.add_xp(-4)

      result(
        true,
        "Trash caught! -4 XP",
        player
      )

    when :bomb
      player.add_xp(-20)
      player.take_damage(15)

      result(
        true,
        "Bomb caught! -20 XP, -15 HP",
        player
      )

    when :coin
      player.add_coins(1)

      result(true, "Coin collected! +1 coin", player)

    when :diamond
      player.add_diamonds(1)
      player.add_coins(3)

      result(
        true,
        "Diamond collected! +1 diamond, +3 coins",
        player
      )

    else
      result(false, "Unknown item", player)
    end
  end

  def super_fish_escapes?(item, player)
    return false unless item.type == :super_fish

    chance = SUPER_FISH_CHANCES.fetch(
      player.lure_level, 0.10
    )

    rand >= chance #like spliting the coin random chances 
  end

  private

  #set-up the lure level will determine the supe fish result 
  def resolve_fish(item, player, super_fish_checked: false)
    if item.type == :super_fish && !super_fish_checked
      if super_fish_escapes?(item, player)
        return result(false, "Super fish escaped!", player)
      end
    end

    reward = FISH_REWARDS.fetch(item.type) # take ewad fom item type 

    player.add_xp(reward[:xp])
    player.add_score(reward[:score])
    player.add_coins(reward[:coins])
    player.heal(reward[:health])

    result(
      true,
      "#{reward[:label]} caught! +#{reward[:xp]} XP",
      player
    )
  end

  def result(caught, message, player)
    Result.new(
      caught: caught,
      message: message,
      game_over: player.game_over?
    )
  end

end


#receives the first collision and decides the result 