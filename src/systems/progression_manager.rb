# frozen_string_literal: true

class ProgressionManager
  # Each threshold is the first XP value in the new round.
  ROUND_THRESHOLDS = { 2 => 250, 3 => 500, 4 => 750 }.freeze
  # Entering Round 5 immediately ends the trip in victory.
  VICTORY_ROUND = ROUND_THRESHOLDS.keys.max + 1
  VICTORY_XP = 1_000

  Event = Struct.new(:type, :round_number, :message, keyword_init: true)

  attr_reader :round_number

  def initialize
    @round_number = 1
  end

  def update(xp)
    return [] if victory?

    # A catch can take the player past the finish line in one go.
    if xp >= VICTORY_XP
      @round_number = VICTORY_ROUND
      return [Event.new(type: :victory, round_number: @round_number,
                        message: "Round #{@round_number} reached! You win!")]
    end

    # XP penalties never take away an unlocked round.
    previous_round = @round_number
    ROUND_THRESHOLDS.each do |round, threshold|
      @round_number = round if round > @round_number && xp >= threshold
    end
    return [] if @round_number == previous_round

    [Event.new(type: :round_changed, round_number: @round_number,
               message: "Round #{@round_number} unlocked!")]
  end

  def victory?
    @round_number == VICTORY_ROUND
  end
end
