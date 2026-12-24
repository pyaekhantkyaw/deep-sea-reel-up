# frozen_string_literal: true

require 'gosu'

module DeepSea
  class AudioManager
    MUSIC_VOLUME = 0.4
    EFFECT_VOLUME = 0.55
    DIRECTORY = File.expand_path('../../assets/audio', __dir__)
    EFFECT_FILES = {
      fish_caught: 'fish_caught.wav', fish_escaped: 'fish_escape.wav',
      bomb_caught: 'bomb.wav', trash_caught: 'trash.wav',
      diamond_collected: 'diamond.wav', coin_collected: 'coin.wav',
      shop_opened: 'shop_open.wav', round_changed: 'level_up.wav',
      purchase_success: 'purchase_success.wav', purchase_fail: 'purchase_fail.wav',
      victory: 'master.wav'
    }.freeze

    def initialize
      @tracks = {
        day: load_music('day2.ogg') || load_music('day_theme.ogg'),
        night: load_music('night_theme.ogg')
      }
      @effects = EFFECT_FILES.transform_values { |name| load_effect(name) }
      @muted = false
      @shop_open = false
    end

    # Optional audio files should never prevent a trip from starting.
    def load_music(filename)
      path = File.join(DIRECTORY, filename)
      Gosu::Song.new(path) if File.file?(path)
    rescue StandardError => e
      warn "Music unavailable (#{filename}) - #{e.message}"
      nil
    end

    def load_effect(filename)
      path = File.join(DIRECTORY, 'effects', filename)
      Gosu::Sample.new(path) if File.file?(path)
    rescue StandardError => e
      warn "Effect unavailable (#{filename}) - #{e.message}"
      nil
    end

    def play_phase(phase)
      phase = phase.to_s.downcase.to_sym
      return unless @tracks.key?(phase)

      if phase != @current_phase
        @current_song&.stop
        @current_phase = phase
        @current_song = @tracks[phase]
      end
      sync_music
    end

    def play_effect(name)
      sample = @effects[name]
      return false unless sample

      if name == :victory
        return false if @muted
        @fanfare&.stop
        @fanfare = sample.play(EFFECT_VOLUME)
      else
        sample.play(EFFECT_VOLUME)
      end
      true
    end

    def open_shop
      @shop_open = true
      sync_music
    end

    def close_shop
      @shop_open = false
      sync_music
    end

    def toggle_mute
      @muted = !@muted
      @fanfare&.stop if @muted
      sync_music
      @muted
    end

    def muted?
      @muted
    end

    def stop
      @current_song&.stop
      @shop_sound_channel&.stop
      @fanfare&.stop
      @current_phase = @current_song = @shop_sound_channel = @fanfare = nil
      @shop_open = false
    end

    private

    # M covers the ocean music and the shop track. Short action cues stay audible.
    # A stopped song and a paused song both need play when returning to sea.
    def sync_music
      if @muted || !@shop_open
        @shop_sound_channel&.stop
        @shop_sound_channel = nil
      end

      if @muted
        @current_song&.stop
      elsif @shop_open
        @current_song.pause if @current_song&.playing?
        @shop_sound_channel ||= @effects[:shop_opened]&.play(EFFECT_VOLUME)
      elsif @current_song && (@current_song.paused? || !@current_song.playing?)
        @current_song.volume = MUSIC_VOLUME
        @current_song.play(true)
      end
    end
  end
end
