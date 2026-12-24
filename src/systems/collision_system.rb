require_relative '../fishing_line'  # we loaded the fishing_line file to reuse hook -- widht , height, x and y 

class CollisionSystem 
  def first_collision(fishing_line, spawn_manager)
    return nil unless fishing_line.descending?  # check collisions ONLY when hook goes down 

    #if any pat of the fish were tocuhed, it will detect 
    #Create the hook's collision rectangle so any fish overlapping it can be caught
    hook_left = fishing_line.hook_x - FishingLine::HOOK_WIDTH / 2.0   # hook_x is usually the center, so we move left by half the width

    hook_top = [
      fishing_line.previous_hook_y,
      fishing_line.hook_y 
    ].min   # the highest point reached by the hook

    hook_bottom = [ 
      fishing_line.previous_hook_y ,
      fishing_line.hook_y 
  ].max + FishingLine::HOOK_HEIGHT  #find the bottom edge of the hook 

  hook_right = hook_left + FishingLine::HOOK_WIDTH  #right edge rect

  collisions = []  #array storing collided fish 

  spawn_manager.each_item do |item|
      next unless overlaps?(
        hook_left, hook_top, hook_right, hook_bottom, item
      )

      collisions << item
    end 
    collisions.min_by { |item| item.y }
  end 

  private # methods below only can only be used inside this class 

  def overlaps?(left, top, right, bottom, item)
    #calcualting the fish boundary 
    item_right = item.x + item.width 
    item_bottom = item.y + item.height 

    #Checks whether the hook rectangle overlaps the fish rectangle. 
    #If all four conditions are true, a collision is detected and the fish is caught.
    left < item_right && 
      right > item.x && 
      top < item_bottom && 
      bottom > item.y 
  end 
end 