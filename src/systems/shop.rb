# frozen_string_literal: true

class Shop
  Result = Struct.new(
    :success, :message, :upgrade_type, :level,
    keyword_init: true
  )

  UPGRADES = {
    rod: {
      label: "Fishing rod",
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
      costs: { 2 => 10, 3 => 25 }
    },

    boat: {
      label: "Boat Appearance",
      currency: :diamonds,
      level_reader: :boat_style_level,
      upgrade_method: :upgrade_boat_style,
      costs: { 2 => 1, 3 => 3 }
    }
  }.freeze

  def level_for(player, upgrade_type)
    player.public_send(UPGRADES.fetch(upgrade_type)[:level_reader])
  end

  def next_cost(player, upgrade_type)
    config = UPGRADES[upgrade_type]
    return nil unless config

    config[:costs][level_for(player, upgrade_type) + 1]
  end

  def currency_for(upgrade_type)
    config = UPGRADES[upgrade_type]
    config && config[:currency]
  end

  def purchase(player, upgrade_type)
    config = UPGRADES[upgrade_type]
    return failure("Unknown upgrade", upgrade_type) unless config

    cost = next_cost(player, upgrade_type)
    return failure("#{config[:label]} is already at maximum level", upgrade_type) unless cost

    currency = config[:currency]
    balance = player.public_send(currency)
    if balance < cost
      shortfall = cost - balance
      unit = shortfall == 1 ? currency.to_s.delete_suffix("s") : currency.to_s
      return failure("You need #{shortfall} more #{unit} for this upgrade.", upgrade_type)
    end

    paid = currency == :coins ? player.spend_coins(cost) : player.spend_diamonds(cost)
    return failure("Not enough #{currency}", upgrade_type) unless paid

    unless player.public_send(config[:upgrade_method])
      # No purchase should consume currency if the level could not be applied.
      currency == :coins ? player.add_coins(cost) : player.add_diamonds(cost)
      return failure("Upgrade could not be applied", upgrade_type)
    end

    level = level_for(player, upgrade_type)
    Result.new(
      success: true, message: "#{config[:label]} upgraded to level #{level}!",
      upgrade_type: upgrade_type, level: level
    )
  end

  private

  def failure(message, upgrade_type)
    Result.new(success: false, message: message, upgrade_type: upgrade_type, level: nil)
  end
end
