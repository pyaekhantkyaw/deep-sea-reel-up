# Deep Sea Reel-Up

A pixel-art fishing game built with **Ruby** and **Gosu**. Your boat stays in one spot, so timing is everything. Drop the hook through gaps in three moving rows to reach the Abyss, where a super fish is worth 50 XP.

[Play locally](#play-locally) · [Controls](#controls) · [How the game works](#how-the-game-works) · [Project history](#project-history)

<p align="center">
  <img src="docs/gameplay.gif" width="680" alt="Deep Sea Reel-Up title screen followed by a cast past three rows of fish to catch a rare fish in the Abyss">
</p>

## Play locally

You’ll need Git, Ruby and a graphical desktop. The enhanced edition was tested on Linux with Ruby 3.2.2 and Gosu 1.4.6.

On macOS, run `brew install sdl2` first. See Gosu’s setup guides for [macOS](https://github.com/gosu/gosu/wiki/Getting-Started-on-OS-X) and [Linux](https://github.com/gosu/gosu/wiki/Getting-Started-on-Linux).

```sh
git clone https://github.com/pyaekhantkyaw/deep-sea-reel-up.git
cd deep-sea-reel-up
gem install gosu -v 1.4.6
ruby main.rb
```

Press **Space** to start, then press it again to cast. The hook reels in automatically after the first contact or when it reaches the bottom.

## Controls

| Action | Keyboard or mouse |
| --- | --- |
| Start a trip | Space or Enter |
| Cast | Space or click the water |
| Pause and resume | P or Esc |
| Open or close the shop | S |
| Buy a rod upgrade, lure upgrade or boat paint | 1, 2 or 3 in the shop |
| Show or close the guide | H |
| Toggle music | M |
| End a trip | Pause, then press Q twice to confirm |
| Play again | R or Enter on the results screen |

## How the game works

Reach **1,000 XP** before your health runs out. XP unlocks rounds, while your score tracks the value of your catches. Losing XP never takes away a round you have already unlocked.

| Milestone | What changes |
| --- | --- |
| Round 1 · 0 XP | Learn the timing across Shallow, Reef, Deep Sea and Abyss. |
| Round 2 · 250 XP | Base speeds increase by 15% and trash becomes more common. |
| Round 3 · 500 XP | Rare and super fish start darting in short bursts. |
| Round 4 · 750 XP | Base movement speeds reach 1.35 times their Round 1 values. |
| Round 5 · 1,000 XP | The trip ends immediately in victory. |

**When to cast.** Two minutes of daylight alternate with one minute of night. The rows thin out at night, opening gaps for deeper casts. A bomb costs 15 HP and 20 XP, while trash costs 4 XP.

**What to upgrade.** Spend coins on a faster rod to shorten each cast or a better lure to land more super fish. The chance of landing a hooked super fish rises from 20% at level 1 to 50% at level 2 and 100% at level 3. Diamonds appear in the Deep Sea and Abyss and pay for new boat colours.

## Inside the code

The game separates hooking a fish from landing it. A super fish gets one chance to escape when it touches the hook. If it stays on, the player earns XP when the fish reaches the boat.

| Design decision | Implementation |
| --- | --- |
| Detect a catch between frames | [CollisionSystem](src/systems/collision_system.rb) checks the space between the hook’s previous and current positions. If it crosses several items, the shallowest one wins. |
| Apply rewards once | [FishingLine](src/fishing_line.rb) hands off each completed catch once. [CatchResolver](src/systems/catch_resolver.rb) applies the reward or penalty. |
| Switch movement with the Strategy pattern | [StraightSwim and DartingSwim](lib/deep_sea/movement_strategies.rb) share the same update method. [SpawnManager](src/systems/spawn_manager.rb) selects the strategy by fish type and round. |
| Send feedback through events | [GameWindow](src/game_window.rb) publishes events such as `fish_caught` through the [event bus](lib/deep_sea/event_bus.rb). Subscribers update the catch count and trigger sound effects. |

The [pixel art](src/ui/pixel_art.rb) is drawn in Ruby. [OceanView](src/ui/ocean_view.rb) reuses the sprites and backgrounds across frames and maps clicks to the same actions as the keyboard.

### What changed after playtesting

- **Late-round respawns.** A catch leaves a gap for at least 25 seconds. During that time, the round can change or night can fall. [SpawnManager](src/systems/spawn_manager.rb) checks the current round and time of day when the replacement actually spawns.
- **Music after the shop.** Muting the music, opening the shop and unmuting could leave the ocean silent. [AudioManager](lib/deep_sea/audio_manager.rb) now checks the mute setting, shop state and current track together whenever one of them changes.

## Project history

I built Deep Sea Reel-Up for **COS10009** at **Swinburne University of Technology**, earning an **HD(83)**. Following final grading, I iterated on the project with AI assistance to redesign the interface, add pixel art assets, adjust progression and fix bugs. I kept the earlier version on a separate branch so the two implementations can be compared.

| [Academic edition](https://github.com/pyaekhantkyaw/deep-sea-reel-up/tree/academic-version) | [Enhanced edition](https://github.com/pyaekhantkyaw/deep-sea-reel-up/tree/main) |
| :---: | :---: |
| ![Academic edition with a sailboat and colour-coded fish](docs/academic.png) | ![Enhanced edition with a moonlit sea and a super fish on the hook](docs/enhanced.png) |
| Shape-based graphics and an adjustable XP goal | Pixel art, a help screen, pause and replay controls, and a 1,000 XP goal |

[Compare the two branches](https://github.com/pyaekhantkyaw/deep-sea-reel-up/compare/academic-version...main) · [Pyae Khant Kyaw](https://github.com/pyaekhantkyaw) [Linkedin](https://www.linkedin.com/in/pyae-khant-kyaw-591726390/)
