# Stegosaurus Quinceañera

A cozy, silly puzzle game about planning quinceañeras for dinosaurs. You plan the party, press play, and watch felt puppets act out exactly what you planned.

This is the first test build: one room, Estela's twirl, with everything made in code. The controls are stand-ins. It is here to answer two questions: is the puzzle fun, and does the felt, tilt-shift look run well on an iPhone?

## Run it on a Mac

1. Install [Godot 4.8](https://godotengine.org/download/macos/), the standard version, not .NET.
2. Open Godot, choose **Import**, and pick `project.godot` in this folder.
3. Press **Cmd+B** to play.

Drag guests from the table into the room, then press **Rehearse the party**. The buttons in the top left switch the tilt-shift, the fuzz, and whether puppets move on twos (the default) or smoothly, next to the frame rate.

## Run it on an iPhone

You need Xcode, a cable and an Apple ID signed in to Xcode. The iOS Simulator can't run this renderer, so use a real phone.

1. In Godot, choose **Editor > Manage Export Templates** and install the 4.8 templates.
2. Choose **Project > Export > iOS**. Fill in your **App Store Team ID**, and change the bundle identifier from `com.example…` to one of your own.
3. Press **Export Project** and save into `build/ios`.
4. Open the `.xcodeproj` it makes, pick your phone, and press Run.

Export from the Godot window, not with `--headless`. Godot can only prepare the iOS shaders in advance when it has a window, and without that the game may freeze when it first draws.

On the phone, compare the frame rate with each **Fuzz** setting, and with **Tilt-shift** on and off. The target is a steady 60.

## Where things are

| File | What it does |
| --- | --- |
| `scripts/room_rules.gd` | The puzzle rules, with no visuals |
| `scripts/rehearsal_room.gd` | Dragging, undo, and acting out the plan |
| `scripts/puppet.gd` | The skeleton, stuffed felt tubes and floppy bones every puppet shares |
| `scripts/estela.gd`, `abuela.gd`, `tio.gd`, `cousin.gd`, `cake.gd` | One file per puppet |
| `scripts/guest.gd` | Moves and bounces the guests, and holds their moods |
| `scripts/pace.gd` | The clock that makes puppets move smoothly or on twos |
| `scripts/felt.gd` | Felt materials, patterns, buttons and stitches |
| `scripts/play_set.gd` | The toy room and the craft table around it |
| `scripts/hud.gd` | Plain controls, to be replaced by the felt UI |
| `shaders/felt.gdshader` | Felt, stitches and fuzz |
| `shaders/tilt_shift.gdshader` | The tilt-shift blur |

## Checks

```sh
# Tries all 17,160 layouts and expects exactly 4 solutions.
godot --headless --path . --script res://tests/test_rules.gd

# Plays a bad plan and a good plan with real drags, saving screenshots.
godot --path . --script res://tests/playthrough.gd -- /tmp

# Saves a close-up of every asset, for art reviews.
godot --path . --script res://tools/review_shots.gd -- /tmp
```
