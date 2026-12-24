#purpose to keep the event system organised and 
# reduces the chance of naming coflicts with other class
module DeepSea
  class EventBus
    def initialize
      @listeners = Hash.new { |hash, event| hash[event] = [] } #creates an empty array if that event does not exist yet.
    end

    # Prevents the program from crashing when a missing key come.
      # Creates an empty hash (dictionary). If someone accesses an event that doesn't exist yet,
      # Ruby automatically triggers this block, passing in the dictionary (hash) and missing key (event).
      # It instantly creates a new, empty array [] for that event.
    # Register a block to respond to an event.

    # 1. Subscribe to the event (save the block to a variable)
    def subscribe(event_name, &block)

      # raise ensures the method fails loudly right away if no block is passed,
      # rather than breaking mysteriously further down the line.
      raise ArgumentError, "A block is required" unless block

      @listeners[event_name] << block

      # Return the block so it can be unsubscribed later.
      block
    end

    # Announce an event to every registered listener.
    # 2. Publish the event (triggers the block)
    # **data means: take any extra named arguments passed in and bundle them into a hash.
    def publish(event_name, **data)
      @listeners[event_name].each do |listener|
        listener.call(data)
      end
    end

    # Remove an existing listener.
    # 3. Unsubscribe | If we publish again after this, nothing happens because the block is gone.
    def unsubscribe(event_name, listener)
      @listeners[event_name].delete(listener)
    end
  end
end
