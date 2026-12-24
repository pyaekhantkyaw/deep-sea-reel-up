#upgrade systems go 
# rod --> coins --> level2( 10 ) -->  level3 ( 25 )
# lure --> coins --> level2 ( 10 ) --> level3 ( 25 )
#boat appearance -- > diamonds --> level 2 ( 1 ) -- > level 3 ( 3 ) 


#the shop will be accessible using  "S" KEY 
# WILL pause the game while open 
class Shop 

  Result = Struct.new(
    :success, :message, :upgrade_type, :level, 
    keyword_init: true 
  )

  UPGRADES = { 
    rod: {
      label: "Fishing rod" , 
      currency: :coins, 
      level_reader: :rod_level, 
      upgrade_method: :upgrade_rod, 
      costs: { 2 => 10, 3 => 25 }
    }, 

    lure: { 
      label: "Lure", 
      currency: :coins,
      level_reader: :lure_level, 
      upgrade_method: :upgrade_lure, 
      costs: { 2 => 10, 3 => 25}
    }, 

    boat: { 
      label: "Boat Appearance", 
      currency: :diamonds, 
      level_reader: :boat_style_level, 
      upgrade_method: :upgrade_boat_style, 
      costs: { 2 => 1, 3 => 3 }
    }
  }.freeze 

  def next_cost(player, upgrade_type)
    config = UPGRADES[upgrade_type]
    return nil unless config 

    current_level = player.public_send(
      config[:level_reader]
    )
    config[:costs][current_level + 1 ] 
  end 

  def currency_for(upgrade_type) 
    config = UPGRADES[upgrade_type] 
    config && config[:currency] 
  end 

  def purchase(player, upgrade_type) 
    config = UPGRADES[upgrade_type]
    
    puts config.inspect  #debugging check point must redelect those pust back 
  
    return failure("Unknown upgrade", upgrade_type) unless config 

    current_level = player.public_send(
      config[:level_reader]
    )
    next_level = current_level + 1 
    cost = config[:costs][next_level] #shop will know it reached max 

    if cost.nil? 
      return failure( 
        "#{config[:label]} is already at maximum level", 
        upgrade_type 
      )
    end 

    paid = case config[:currency] 
            when :coins 
              player.spend_coins(cost)
            when :diamonds 
              player.spend_diamonds(cost)
            else 
              false 
            end 
    unless paid 
      return failure( 
        "Not enough #{config[:currency]}", 
        upgrade_type 
      )
    end 
    
    puts "Before: #{player.rod_level}"
    upgraded = player.public_send( 
      config[:upgrade_method] 
    ) #dynamcally invokes a method on player using the symbol UPGRADES keeping pruchase DRY
    puts "After: #{player.rod_level}"

    unless upgraded
      #Refund if the upgrade could not be applied. 
      if config[:currency] == :coins 
        player.add_coins(cost)
      else 
        player.add_diamonds(cost)
      end 

      return failure("Upgrade could not be applied", upgrade_type) 
    end 

    Result.new(
      success: true, 
      message: "#{config[:label]} upgraded to level #{next_level}!", 
      upgrade_type: upgrade_type, 
      level: next_level 
    )
  end 

  private 
  
  def failure(message, upgrade_type) 
    Result.new(
      success: false, 
      message: message, 
      upgrade_type: upgrade_type, 
      level: nil 
    )
  end 
end 
  