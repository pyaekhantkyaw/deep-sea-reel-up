
#darting swim will be for the later round 
module DeepSea
  class StraightSwim
    def update(item, frame_scale)
      item.x += item.speed * frame_scale
    end
  end

  class DartingSwim
    CRUISE_FRAMES = 54.0 #reference frames
    BURST_FRAMES = 10.0
    BURST_MULTIPLIER = 1.8

    def initialize
      @phase = :cruising
      @elapsed_frames = 0.0
    end

    #same update method but different reaction 
    #straight swim move continously at the normal speed 
    #daring swim alterantes betweeen normal speed and faster brusts.
    def update(item, frame_scale) #polymorphism example to remeber 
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
      loop do
        duration = if @phase == :cruising
                     CRUISE_FRAMES
                   else
                     BURST_FRAMES
                   end

        break if @elapsed_frames < duration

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


#calculation 
#darting swim cycle. is 54 frame nroaml and 20 brust 
#with cursing 1x speed, brust mean 1.8 speed 
##base speed of 1.8 and frame_scale = 1 
# item.x += item.speed * frame_scale 
# 10 + 1.8 x 1 = 11.8 (cursing)
# 10 x 1.8 x 1 = 3.24 (move 3.24 pixels in that update rather than 1.8)

# if 54 crusiing frame have elapsed, swtichs to brusting 
# subtract the completed phase duration from @elapsed_frames. 
# after 10 brust frames, swtiches back to :curising 
# cycle repeats 