
#darting swim will be for the later round 
module DeepSea
  class StraightSwim
    def update(item, frame_scale)
      #item.x = horizontal position of the item,
      # item.speed = Velocity & Direction,
      #frame_scale = time elapsed since last update
      item.x += item.speed * frame_scale
    end
  end

  class DartingSwim
    CRUISE_FRAMES = 54.0 #Duration of the cruising phase in frames
    BURST_FRAMES = 10.0#Duration of the bursting phase in frames
    BURST_MULTIPLIER = 1.8 #The speed multiplier during the bursting phase

    def initialize
      @phase = :cruising
      @elapsed_frames = 0.0
    end

    def update(item, frame_scale)
      @elapsed_frames += frame_scale
      change_phase_if_needed

      speed = if @phase == :bursting
                item.speed * BURST_MULTIPLIER
              else
                item.speed
              end

      # Darting always moves left to right.
      item.x += speed * frame_scale
    end

    private

    def change_phase_if_needed
      loop do # for the infinite loop, to keep checking and stop when hits break 
        duration = if @phase == :cruising
                     CRUISE_FRAMES
                   else
                     BURST_FRAMES
                   end

        break if @elapsed_frames < duration # check if stopwatch has reacher the target. 

        @elapsed_frames -= duration

        @phase = if @phase == :cruising
                   :bursting
                 else
                   :cruising
                 end
      end
    end
  end
end
