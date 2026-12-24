require_relative '../fishing_line'  # we loaded the fishing_line file to reuse hook -- widht , height, x and y 

class CollisionSystem 
  def first_collision(fishing_line, spawn_manager)
    return nil unless fishing_line.descending?  # check collisions ONLY when hook goes down
    #will immediately return if the line is not dropping -- no fish then pull up back.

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

  #will find the highest object on the scrren that touched the hook. 
  spawn_manager.each_item do |item| #will look at every spawned object one by one 
      next unless overlaps?(
        hook_left, hook_top, hook_right, hook_bottom, item
      ) #checking if the hook touch any of that area

      collisions << item #if touched then it stored inside the collision 
    end 
    collisions.min_by { |item| item.y } #pick the top-most hit: look at the touching item and return smallest value, 
  
  end 

  private # methods below only can only be used inside this class 

  def overlaps?(left, top, right, bottom, item) #AABB axis-aligned bounding box collision detection algorithm
    #Calculating the boundaries of the fish rectangle
    #calcualting the fish boundary 
    item_right = item.x + item.width 
    item_bottom = item.y + item.height 

    #Checks whether the hook rectangle overlaps the fish rectangle. 
    #If all four conditions are true, a collision is detected and the fish is caught.

    left < item_right &&  #the hook left edge isn't too far to the left of the fish 
      right > item.x &&  #the hook right edge isn't too far to the right of the fish
      top < item_bottom &&  #the hook top edge isn't too far above the fish
      bottom > item.y  #the hook bottom edge isn't too far below the fish
  end 
end 