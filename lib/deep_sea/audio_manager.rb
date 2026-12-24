require 'gosu'

module DeepSea 
  class AudioManager 
    MUSIC_VOLUME = 0.2
    EFFECT_VOLUME = 0.55
    
    # used Hash to allow mapping an event name to a file name
    # @audio_manager.play_effect(:fish_caught)  later will work 
    EFFECT_FILES = { 
      fish_caught:  'fish_caught.wav', 
      fish_escaped: 'fish_escape.wav', 
      bomb_caught: 'bomb.wav', 
      trash_caught: 'trash.wav', 
      diamond_collected: 'diamond.wav', 
      coin_collected: 'coin.wav', 
      shop_opened: 'shop_open.wav', 
      round_changed: 'level_up.wav', 
      purchase_success: 'purchase_success.wav', 
      purchase_fail: 'purchase_fail.wav', 
      victory: 'master.wav'
  }.freeze   

    def initialize 
      @music_directory = File.expand_path( 
        '../../assets/audio', __dir__  #directory containing the ruby file 
      )

      @effects_directory = File.join(
        @music_directory, 'effects'
      )  #will create the path to the effects folder by combing two parts

      @tracks = {
        day: load_music('day2.ogg'), 
        night: load_music('night_theme.ogg')
      } 

      @effects = {}  #creates an empty hash to store effects 

      #using the "each" loop iteration 
      # Each loop: repeats for every item
      index = 0
      while index < EFFECT_FILES.length
        effect_name, filename = EFFECT_FILES.to_a[index] #to retrieve the key-value pair 
        #.to_a will convert hash into array key-value pairs

        @effects[effect_name] = load_effect(filename)
        puts "#{effect_name} => #{@effects[effect_name].inspect}"

        index += 1 
      end

      #nth will be assigned here
      @current_phase  = nil 
      @current_song = nil 

      @shop_open = false
      @shop_sound_channel = nil

      @muted = false 
    end 

    #load music without crashing if a file is missing.
    def load_music(filename)  #method with arguement
      path = File.join(@music_directory, filename)

      unless File.file?(path)
        puts "[AUDIO] Missing file: #{path}"
        return nil 
      end 

      Gosu::Song.new(path) #load the music 

      #excepetion handling 
      #capture the exception object inside error
      #standard way to handle a error by wrapping in a code 
    rescue StandardError => error
      puts "[AUDIO] Could not load #{filename}: #{error.message}"
      nil 
    end 

    # Load a short sound effect. 
    def load_effect(filename) 
      path = File.join(@effects_directory, filename) 

      if !File.file?(path)  #if the file is not exit
        puts "[AUDIO] Missing effect: #{filename}" 
        return nil 
      end 

      Gosu::Sample.new(path) 

    rescue StandardError => error 
      puts "[AUDIO] Effect error: #{error.message}"
      nil 
    end 

    # Play either day or night music. 
    def play_phase(phase)
      new_phase = phase.to_s.downcase.to_sym #converting the varriable phase into a lowercase symbol.

      return unless [:day, :night].include?(new_phase)  #if the arrary doesn't contains the value exit 
      return if @current_phase == new_phase  #avvoid replaying same music

      @current_song.stop if @current_song #stop current song if a song exit

      @current_phase = new_phase 
      @current_song = @tracks[new_phase]

      return if @muted || @shop_open || @current_song.nil?  #to mute audio when shop open or muted

      @current_song.volume = MUSIC_VOLUME 
      @current_song.play(true)

      puts "[AUDIO] Playing #{new_phase} music"
    end 

    # Play one sound effect by its symbol. 
    def play_effect(effect_name) 
      puts "[AUDIO] Requested #{effect_name}"

      sample = @effects[effect_name] 

      return false if sample.nil?  #if i didn't put song, stop execut the current and return false 

      sample.play(EFFECT_VOLUME)

      true 
    end 

    
    def open_shop
      return if @shop_open

      @shop_open = true

    # Pause the currently playing day/night music when the shop open
      if @current_song && @current_song.playing?
        @current_song.pause
      end

    # Play shop-opening sound and remember its channel.
      shop_sound = @effects[:shop_opened]

      if shop_sound
        @shop_sound_channel = shop_sound.play(EFFECT_VOLUME)
      end
    end

    def close_shop
      return unless @shop_open

      @shop_open = false

        # Stop the shop-opening sound if it is still playing.
      if @shop_sound_channel
        @shop_sound_channel.stop
        @shop_sound_channel = nil
      end

      # Resume the previous ocean song from its paused position.
      if !@muted && @current_song && @current_song.paused?
        @current_song.play(true)
      end
    end


    #music toggle for the M key! 
    def toggle_mute 
      @muted = !@muted 

      puts "[ADUIO] Muted: #{@muted}"

      if @muted 
        @current_song.stop if @current_song 
      elsif !@shop_open && @current_song
        puts "[AUDIO] Song: #{@current_song.inspect}"

        @current_song.volume = MUSIC_VOLUME
        @current_song.play(true)
      end 

      @muted 
    end 

    def muted? 
      @muted 
    end 
    
    # Stop the background music
    def stop 
      @current_song.stop if @current_song 
    end 
  end 
end 