# Making a new dinosaur

From two drawings to somebody who walks, talks and has feelings. Every character gets the same wool, stitches, lips, brows, lids, sounds and steps, so the work that's left is her own shape, clothes and personality.

A plain character is about 20 lines in `art/<name>.py`. Start from a copy of one of these:

| Copy | For |
| --- | --- |
| `art/sample.py` | Somebody on two legs, with arms |
| `art/sample_four.py` | Somebody on all fours |
| `art/papa.py`, `art/tia.py` | A guest in clothes: a jacket, a dress, a hat |
| `art/valentina.py` | Feathers, patches, big teeth, a stitched snout |

## What you need

- **A turnaround**: her side, front, back and three-quarter view in one row. It decides her body.
- **An expressions sheet**: two rows of four faces. It decides her head, eyes and every mood. Where the two drawings disagree about the face, this one wins.
- Python with `numba`, `scikit-image`, `scipy`, `trimesh`, `embreex`, `xatlas` and `pillow`, and Godot.

Put the drawings in the folder that `CONCEPT_ART` names, as `<name>-turnaround.png` (or `guests/<name>-sheet.png`) and `expressions/<name>-expressions.png`. Or pass `--sheet` and `--faces`. If her sheet shows her from straight ahead, add `--turn 0`.

## One command

```sh
python tools/make_character.py <name> shapes   # Bare shapes under the drawing. About a minute.
python tools/make_character.py <name> face     # Every sound, and checks on the mouth. About a minute.
python tools/make_character.py <name> draft    # The whole thing in the game at 1024 pixels. About 5 minutes.
python tools/make_character.py <name> final    # Full size. About 10 minutes.
python tools/make_character.py <name> look     # Only the pictures again, after changing her script.
```

Pictures land in `build/characters/`. `<name>-board.jpg` has each row of the drawing above the same row of the model. `<name>-moving.jpg` has every sound, angry brows from three sides, her chin from below, and steps and a crouch.

Work in that order. A wrong body costs a minute to fix in `shapes` and ten in `final`. Several characters can build at once; give each `--threads 1`.

## Steps

**1. Read her body off the side view.** Open the turnaround and note, in pixels: the floor, the middle of her body, and 8 to 14 circles that fill her from neck to tail tip as `(x, y, radius)`. She should look left. Then name her joints along it: hips, chest, neck (two or more for a long one), head, tail. `scale` is meters to a pixel: Estela is about 0.9 m tall, and the family lineup has everybody's size beside hers.

**2. Legs and arms.** `legs` and `arms` take circles too, with how far out to the side they are, which you read off the front view. All legs get a hip, knee and ankle, and stay planted when her body dips.

**3. Her head.** `head_at(x, y, size, kind)` starts from a head that already works: `round`, `chubby`, `dome`, `slim` or `broad`, in `HEADS` in `art/dinosaur.py`. Run `shapes`, hold it against the expressions sheet, then copy the closest one into her file and change its numbers: crown, snout, jaw, cheek, bridge, and where the eyes are. Judge the three-quarter view, since that is how the sheet is drawn.

**4. Her own things.** Each goes on a bone of its own, so it can move:

- `cord` for anything rolled: horns, crests, curls. `lump` for anything round.
- `plate`, `leaf`, `flower`, `bow`, `beads`, `curls`, `button`, `patch`, `feather` and `pegs` (teeth).
- `part(shape, …)` for a shape of your own, like the frill in `art/sample_four.py`.
- Cloths: `looped` (curly wool), `felted`, and `cloth(…)` with `cotton`, `gingham`, `spotted`, `stripes`, `wood` or `plain`.
- Ball gowns are made in `art/couture.py` and hung in Blender's cloth simulation. `art/estela_dress.py` is the one to copy.

**5. What moves, and how she feels.** These go in the same file, and the game reads them by itself:

```python
w.soft("tail2", "tail3", limp=0.12, way="back")      # Swings by itself.
w.joins("crest", "raise", turn=(0.35, 0, 0))          # Her crest stands up when she's startled.
w.moods(smug={"smile": 0.6, "lid": 0.34, "up_r": 0.5}) # A face of her own.
w.looks("rest", "happy", "smug", "delighted", "sad", "startled", "cross", "laughing")  # The order on her sheet.
```

Everybody already has the moods in `scripts/face_rig.gd` and `scripts/kin.gd`. Give each character at least one belonging that joins in with her face, the way Papá's mustache and Abuela's hairpins do.

**6. Put her in a scene.** No code needed:

```gdscript
var rosa := Character.create("rosa")
add_child(rosa)
rosa.speak("Who moved my cake?", &"cross")
```

Only when she acts like nobody else, add `scripts/rosa.gd` with `extends Character`, set `who = "rosa"` in `_init`, and override `act`. `scripts/papa.gd` shows how far that can go.

**7. Critique, then finish.** Look at both boards at full size and write down what differs from the drawing, before anybody else does. The checks catch broken faces, not the wrong character. For the look of wool, color and clothes, hand the boards, the drawings and her file to GPT 6.3 Astra (`codex_yolo` on the Mac) and ask for the biggest differences and the numbers to change. Then run `final`, and film her talking before you call her done.

## What the checks look for

Every one of these went wrong once. `make_character.py` prints `PROBLEM` for:

- A closed mouth that gapes. Nobody rests slackjawed.
- "Oh" and "oo" that aren't round, or lips that fold or tear on the way from one sound to the next.
- Angry brows that go into the eyes. They turn from the bridge of the nose.
- Missing face shapes or joints, joints that break in a step, feet off the floor.
- More than 400,000 triangles, which is too many for a phone.

## What to look for yourself

- **Head**: round from every side, not flat on top, with room for brows above the eyes. The jaw is round too.
- **Eyes**: the size and the pupils of the sheet. Sunk into sockets, not stuck on.
- **Mouth**: watch the steps between sounds, not only the sounds. Look from below, where a shallow chin lets the tongue show.
- **Teeth**: blunt, cream and behind the lips. Friendly, never scary.
- **Trimmings**: from the side, does a bow float, or does the skull come through a frill?
- **Movement**: weight, a little anticipation, and nothing that arrives all at once. Stiff bodies and floppy ones were both turned down.
- **Personality**: buttons, stitches and patches stay. They're what makes her handmade.

When you film: wait until Godot is done importing, and look at the finished frames before you show them to anybody.

## How it fits together

| File | What it does |
| --- | --- |
| `art/dinosaur.py` | The kit: body, legs, arms and heads from pixels, and the notes the game reads |
| `art/kin.py` | Wool, the face, lips, brows, lids and trimmings |
| `art/round_mouth.py` | Round mouths that fit any head |
| `art/workshop.py` | Shapes, sewing, textures and the `.glb` |
| `scripts/character.gd` | Plays any character from `models/<name>/<name>.json` |
| `scripts/face_rig.gd` | Moods, sounds, blinks and glances, for everybody |
| `tools/make_character.py` | Builds, checks and compares |
| `tools/check_face.py`, `tools/character_sheet.gd` | The checks, and the pictures |

Changing `kin.py`, `round_mouth.py` or `face_rig.gd` changes everybody. Abuela's, Papá's and Chuy's mouths are approved as they are, so compare them before and after.

## If the likeness is off

- She glares from the front: the wool covers the inner tops of her eyes. Turn `cup` in `head_of(...)` outward, as in `art/renata.py`, before touching her brows.
- The wool looks smooth beside her drawing: raise `thick`. 1.5 to 2 suits a big dinosaur.
- Her eyes look aside: a mood without `look` watches the player.
