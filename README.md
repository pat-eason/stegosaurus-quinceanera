# Stegosaurus Quinceañera

A cozy, silly puzzle game about planning quinceañeras for dinosaurs. You plan the party, press play, and watch felt puppets act out exactly what you planned.

This build is Estela's whole stage: plan the place, the dress, the food and the decorations, then seat the guests and throw the party. Everything the player makes shows up on the big day.

## Run it on a Mac

1. Install [Godot 4.8](https://godotengine.org/download/macos/), the standard version, not .NET.
2. Open Godot, choose **Import**, and pick `project.godot` in this folder.
3. Press **Cmd+B** to play.

The four parts can be done in any order. The big day opens when all four are made.

The title offers two versions of the game to compare. They share the same puppets, sounds and controls.

- **Seat the family** is the puzzle version: four of Estela's placement puzzles in a row. Put guests and decorations where everyone is happy, then watch Estela twirl. Planning is in `scripts/activities/placement.gd`, the party in `party_show.gd`, the rules in `scripts/placement_rules.gd`, and all 16 layouts in `data/estela.json`. The first four are staged. When a guest goes into the punch, the party plays as a short film: `scripts/ui/film.gd` is the camera, and picks angles that suit wherever everyone is standing. The other mishaps are only filmed as far as the entrance. "Less motion" turns films off.
- **Fix up the hall** is the cozy version: sweep a dusty hall, decorate it with whatever turns up, then invite the family. There are three halls. Sweeping and decorating are in `scripts/activities/fix_up.gd`, the party in `hall_party.gd`, the dust in `scripts/hall/dust.gd`, and the decorations in `scripts/props/decor.gd`.

Each sitting adds a line to `play_log.txt` in the game's data folder: which version, how long, and where it stopped. It stays on the computer. "Start over" in Settings resets both versions for a new player.

The parts below came before it. They still work, but the title no longer leads to them.

| Part | The puzzle |
| --- | --- |
| Place | Each paper tab moves two pieces of furniture. Clear the gold carpet. |
| Dress | Fit the paper pieces on two scraps so every stripe runs down the gown. |
| Food | Work out Abuela's coffee-stained recipe from her face and the clues left on the card. |
| Décor | Fold once, snip three times, and match Mamá's banner. |
| The big day | Seat everyone. Stop the moment something goes wrong, move a guest, and go again. |

### Controls

The prompts on screen follow whatever was used last. **Settings > Button prompts** can force one kind.

| | Mouse or touch | Keyboard | Xbox | PlayStation | Nintendo |
|---|---|---|---|---|---|
| Move | point, drag | arrows or WASD | left stick or D-pad | left stick or D-pad | left stick or D-pad |
| Come closer, turn | wheel, right-drag; on touch pinch, twist | + and -, comma and period | right stick | right stick | right stick |
| See the whole room | the button under the menu | 0 | right stick click | right stick click | right stick click |
| Yes, pick up, sew | click or tap | Enter or Space | A | Cross | A |
| Copy, put away, turn | hold, or right-click | hold Enter | hold A | hold Cross | hold A |
| Back | tap elsewhere | Esc | B | Circle | B |
| Undo | arrow button | Z | X | Square | Y |
| What's in hand: turn, whole row | size button, bubble | T | Y | Triangle | X |
| Ask Abuela | in the menu | H | Y with empty hands | Triangle with empty hands | X with empty hands |
| Drawers and tools | click or tap | Q, E | LB, RB | L1, R1 | L, R |
| Main button | the marigold button | R | RT | R2 | ZR |
| Second button | the cream button | X | LT | L2 | ZL |
| The list while decorating | the "9 of 15" patch | Tab | View | touch pad | - |
| Menu: help, sound, settings | the button at the top right | Esc | Menu | Options | + |

PlayStation pads from before the PS5 show colored symbols, and newer or unknown ones show one color.
**Settings > Holding a button** swaps every hold for a press.

## Run it on an iPhone

You need Xcode, a cable and an Apple ID signed in to Xcode. The iOS Simulator can't run this renderer, so use a real phone.

1. In Godot, choose **Editor > Manage Export Templates** and install the 4.8 templates.
2. Choose **Project > Export > iOS**. Fill in your **App Store Team ID**, and change the bundle identifier from `com.example…` to one of your own.
3. Press **Export Project** and save into `build/ios`.
4. Open the `.xcodeproj` it makes, pick your phone, and press Run.

Export from the Godot window, not with `--headless`. Godot can only prepare the iOS shaders in advance when it has a window, and without that the game may freeze when it first draws.

On the phone, compare the frame rate with each **Fuzz** setting, and with **Tilt-shift blur** on and off. Turn on **Frame rate** in Settings to see it. The target is a steady 60. Computers use Godot's Forward+ renderer and phones use Mobile. If a picture takes too long, `scripts/ui/steady.gd` lowers the sharpness first, then the softest shadows and bounced light.

## Where things are

| File | What it does |
| --- | --- |
| `scripts/game.gd` | The screen: frame, tray, buttons, speech, settings, and moving between parts |
| `scripts/activities/` | One file per part. `activity.gd` is what they share |
| `scripts/craft_rules.gd`, `big_day_rules.gd`, `room_rules.gd` | The puzzle rules, with no visuals |
| `scripts/core/controls.gd` | Which device is in use, and what each button does |
| `scripts/core/party.gd` | What the player has made, wishes and settings, saved to disk |
| `scripts/scrapbook.gd` | Photos of each disaster |
| `scripts/ui/` | The felt interface: patches, buttons, prompts, the quilt and the window onto the play set |
| `scripts/props/` | The gown, set furniture and ingredients |
| `scripts/puppet.gd`, `guest.gd`, `pace.gd` | Skeletons, moods, and moving smoothly or on twos |
| `scripts/estela.gd`, `abuela.gd`, `tio.gd`, `cousin.gd`, `cake.gd` | One file per puppet |
| `art/dinosaur.py`, `scripts/character.gd`, `tools/make_character.py` | The kit for new characters. See `docs/new-character.md` |
| `scripts/felt.gd`, `play_set.gd`, `party_room.gd` | Felt materials, the toy room, and the room as the player decorated it |
| `scripts/rehearsal_room.gd`, `hud.gd` | The first test build, kept for comparing visuals |

## Checks

```sh
# Tries all 17,160 layouts and expects exactly 4 solutions.
godot --headless --path . --script res://tests/test_rules.gd

# Checks that all 16 kinds of party can go well.
godot --headless --path . --script res://tests/test_big_day.gd

# Checks that Xbox, PlayStation and Nintendo pads are recognized.
godot --headless --path . --script res://tests/test_controls.gd

# Plays the whole stage through real input events. Swap in touch, keys, xbox,
# playstation or nintendo, or mishaps to see and stop every disaster.
godot --headless --path . res://tests/play_stage.tscn -- --no-save --with=mouse

# Plays the placement puzzle: every disaster, then the answer. Takes the same devices.
godot --headless --path . res://tests/play_placement.tscn -- --no-save --with=mouse

# Sweeps, decorates and throws the party in the hall. Takes the same devices.
godot --headless --path . res://tests/play_hall.tscn -- --no-save --with=mouse
godot --headless --path . res://tests/play_look.tscn -- --no-save --with=mouse

# Checks the listed answers and disasters of all 16 placement puzzles.
godot --headless --path . --script res://tests/test_placement.gd

# Saves pictures of any part. --ready starts with everything made, --phone uses the phone layout.
godot --path . --resolution 1280x720 res://tools/shots.tscn -- --no-save --ready --out=/tmp --open=bigday shot:bigday

# Plays the old test room: a bad plan and a good plan with real drags, saving screenshots.
godot --path . --script res://tests/playthrough.gd -- /tmp

# Saves a close-up of every asset, for art reviews.
godot --path . --script res://tools/review_shots.gd -- /tmp
```

## Big parties

`scripts/crowd.gd` draws hundreds of background guests. Each shape is a real puppet that is built once, recorded at 12 poses a second and thrown away; `shaders/crowd.gdshader` plays the recordings back. Use `fill(places)`, `watch(point)`, `startle(point)` and `calm()`.

Try it with `godot --path . res://scenes/crowd_test.tscn`: keys 1 to 5 change the size of the party, Space starts the twirl, S switches the crowd's shadows. Add `-- --measure` to time every size.

Average frame on an M1 Pro at 2532×1170, while other apps were open (60 fps allows 16.7 ms). The two crowd rows were timed after the crowd's redesign, the others before it:

| Crowd | Main guests | Frame |
| --- | --- | --- |
| 0 | 7 | 3.7 to 4.0 ms |
| 0 | 96 | 6.5 to 7.5 ms |
| 300 | 7 | 4.6 to 4.7 ms |
| 1,000, no crowd shadows | 7 | 6.2 to 6.4 ms |

No iPhone has been timed yet.

## The other birthday girls

Brígida, Valentina and Renata are puppets on the same rig as the relatives (`scripts/brigida.gd`, `valentina.gd`, `renata.gd`, all on `scripts/birthday_girl.gd`). Pepita, Renata's best friend, is in `pepita.gd`; she has no approved design sheet yet.

- For a photo, set `posing = true` to stop the acting and add bone turns with `hold = {"head": Vector3(0.1, 0, 0)}`.
- `mouth` opens the jaw from 0 to 1, `look_at_point()` aims the eyes, and `eyes[0].target` and `eyes[1].target` aim them apart.
- Brígida: `lag`, `sleepy` (eyelids), `snack` (her sunflower). Valentina: `composed`, `coffee`, `Valentina.loose_feather()`. Renata: `crying`, `smile` from -1 to 1, `perch()` (where Pepita stands).
- `godot --path . --fixed-fps 12 --script res://tools/girl_shots.gd -- <folder> [names]` renders each one from every side.

## Sculpted characters

**To make a new one, follow [docs/new-character.md](docs/new-character.md).** One file in `art/`, one command, and she walks, talks and has feelings.

Estela, her face and her gown are built by Python scripts in `art/`, which write the `.glb` and texture files in `models/`. They need Python with `bpy`, `numba`, `scikit-image`, `scipy`, `trimesh`, `embreex`, `xatlas` and `pillow`.

- `python art/estela.py` sculpts her, paints her with scanned wool and writes her face shapes. It takes about ten minutes. `python art/estela.py 1024` makes a quick, coarse one.
- `python art/estela_dress.py [bell slim bow0 crown0 …]` hangs the gown's ruffles in Blender's cloth simulation and sews on the sequins, flowers and bows. Run it after her body.

The props are sewn in Blender by `art/props/make.py`, with the kit in `art/props/sewing.py`. The designs are in `furniture.py`, `party.py`, `tools.py` and `decorations.py` beside it. To put an older version back, take the prop's name out of `models/props/dyes.json`. Each prop names its shapes, seams and patches, and comes out as one mesh, one picture of its folds, and a list of dyes, so the same prop can be any color. `scripts/props/plush.gd` uses a sewn prop wherever there is one, and the older version built from parts where there isn't yet.

```sh
/Applications/Blender.app/Contents/MacOS/Blender -b --python-exit-code 1 -P art/props/make.py -- armchair vacuum
# The old one beside the new one.
godot --path . --script res://tools/prop_pair.gd -- <folder> armchair vacuum
```

`scripts/face_rig.gd` works her face: set `estela.face.mood` to one of `FaceRig.MOODS`, blend a second one with `also` and `also_amount`, and call `estela.face.say("a line")` to make her talk. In scenes, use `estela.feel(mood)`, `estela.flash(mood)` for a quick one, and `estela.speak(line, mood)`. It blinks and looks around by itself. `scripts/skirt.gd` swings the gown.

To look at her:

```sh
# Her two poses from the outfit art. Add fine for a sharper picture.
godot --path . --resolution 1400x1050 --fixed-fps 12 --script res://tools/outfit_pair.gd -- <folder>
# Every mood and sound on one sheet.
godot --path . --resolution 480x480 --fixed-fps 24 --script res://tools/face_sheet.gd -- estela <picture.png>
# Film frames of her talking, walking and twirling in the play set.
godot --path . --resolution 1280x720 --fixed-fps 24 --script res://tools/estela_reel.gd -- <folder>
```
