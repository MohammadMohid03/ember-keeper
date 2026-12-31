# Ember Keeper

A 3D night survival game for Android. You are stranded on an island with one campfire, and it has to stay lit until dawn.

![The title screen: the keeper beside the campfire, with the lighthouse across the water](docs/screenshots/title.jpg)

**[Download the APK for Android](https://github.com/MohammadMohid03/ember-keeper/releases/latest/download/EmberKeeper.apk)** (Android 8.0 or later, 64-bit ARM)

## Screenshots

| ![Lightning over the camp](docs/screenshots/lightning.jpg) | ![The fire sheltered by two walls](docs/screenshots/sheltered-fire.jpg) |
|---|---|
| Lightning gives every creature away, even the ones behind you | Two walls on the windward side shelter the fire from a storm |
| ![The build tray](docs/screenshots/build-tray.jpg) | ![The keeper holding a burning brand](docs/screenshots/lit-brand.jpg) |
| Build torches and walls, craft tools at the fire | A lit brand: carry your own light, or use it to scare them off |

![A night survived, with three stars](docs/screenshots/dawn.jpg)

## The game

- **Light is safety.** The creatures never step into the light. As the fire burns down its circle shrinks, and they
  grow bolder and faster.
- **Fuel is out in the dark.** Gather logs and stones, up to three at a time; each one slows you down.
- **Build and craft.** Torches hold a patch of ground, walls block the way in, an axe and a pick speed up the work, and
  a stone hearth makes the fire burn slower.
- **Three kinds of creature.** The walker stalks you, the snuffer runs for your torches and puts them out, and the
  brute breaks through walls.
- **Storms.** On nights two and three the wind burns an open fire almost twice as fast. Raise walls on the two pale
  pads beside the fire before the storm breaks.
- **Three nights,** about four minutes each, with one to three stars for the fuel left at dawn.

## Controls

| Touch | Does |
|---|---|
| Drag on the lower left | walk |
| Drag on the right half | turn the camera |
| `GATHER` | pick up what is at your feet, chop a fallen tree, break a boulder |
| `FEED FIRE` | put your logs on the fire and your stones on the camp's pile |
| `BUILD` | open the tray of things to build and craft |
| `LIGHT BRAND`, then `SCARE` | take a flame from the fire, then drive nearby creatures back |
| `PAUSE` or the back button | pause |

## Run it from source

Open `project.godot` in Godot 4.7.2 (standard build) and press Play. On a PC the mouse is the finger.

To export, use the presets in `export_presets.cfg`. Android also needs Godot's Android build template and your own
keystore.

Options after `--` on the command line:

| Option | Does |
|---|---|
| `-scenario <1, 2 or 3>` | starts night 1, night 3 or night 2 straight away |
| `-perf` | prints triangles, draw calls and texture memory during a night |

## Project layout

| Path | What |
|---|---|
| `scenes/` | the scenes; `Title.tscn` is the first one, `Island.tscn` is a night |
| `game/` | the GDScript |
| `tuning/` | each night's numbers, and the creature kinds |
| `shaders/`, `materials/`, `ui/` | the flat-colour look and the interface theme |
| `assets/` | sounds and fonts |

## Credits

Made with [Godot Engine](https://godotengine.org). The fonts are by Kenney and the sounds come from Freesound; every
author and licence is listed in [CREDITS.md](CREDITS.md).
