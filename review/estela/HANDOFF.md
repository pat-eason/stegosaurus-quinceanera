# Estela is yours, Astra

## Head: the expressions sheet decides (Pat, 2027-01-01)

`art/estela-expressions.png` decides head, face and eye shape, over every other drawing. The turnaround only guides her body.
Current state beside the sheet: `now/expressions-sheet-vs-model.jpg` (model turned 24 degrees, bottom row front and 50 degrees).
Keep: the dome height, the notches that show the whole round eye, lids that tuck away when open (`FaceRig.TUCK`), pupil 0.40, paired plates, the U-shaped grin.
Work on, in this order:
1. Snout and chin corners at three-quarter: puffier, no boxy edges, and no sharp tip where the far smile corner meets the outline.
2. Sad: deep corners and a pushed-out lower lip. Embarrassed: wavy lip and raised round cheeks, with round blushes.
3. Cheeks that lift into the eyes when she is delighted or laughing, and higher arcs for the closed lids.
4. A soft felt fold above each eye, and a softer gray reflection in the pupil.
5. Steeper brows when sad or apologetic.
Blender is installed on the Mac and may be used to inspect or sculpt, as long as the result comes back as shapes these scripts can build.
Try shapes at `python art/estela.py 1024` first, then the full build, then `art/estela_dress.py bow0 bow1 bow2 crown0 crown1 crown2`.

You are the lead artist on Estela, hands on, not a critic. Make the in-game model look like her concept art. Change the sculpt, face, gown, materials and colors yourself, or start any part over if you have a better way. Pat, whose game it is, has rejected two versions. Pat's words:

- "the in-game models still aren't there… they clearly do not look like the concept art. Estela still looks slackjawed."
- "if the in-game models could match their detail and design then we'd be cooking."
- "Get a strong facial rig for each character. When they're talking they should be expressive - from eyes and eyebrows to lips and furrows"
- "for the dresses pay attention to physics, materials, and design proportions."

## Look at these first

- `art/estela-outfit.png`: the gown and the two poses to match. `art/estela-turnaround.png`: her body.
- `art/estela-rest-and-talking.png` and `art/estela-expressions.png`: her face. Her resting face is the closed, gentle smile.
- `now/`: where she is today. `dress-research/estela-gown.md`: cloth, layers and sizes.

## What is wrong today, most important first

1. **Face.** The art has a broad, soft face, full cheeks that wrap round the ends of the smile, a muzzle that flows into them, heavier brows on a real forehead and soft lids. Ours is narrow, with a thin muzzle and a cream strip running up to the eye. O and OO should make a small round mouth. Laughing should shut her eyes in happy arcs. Blush should be a soft round patch.
2. **Gown from the front.** It splits into two hanging panels with a hard front edge. In the art it gathers softly at the shoulder, under a flower and ribbon, and wraps back around her.
3. **Gold tiers.** They look like heavy brown fleece. They should be sheer and glowing, pink showing through, fine curly fibers, even scallops with a bumpy pink edge and overlapping sequins.
4. **Net.** The folds look like tubes. The art's are airy, irregular and pale at the edges.
5. **Sash, shoulder flower, big bow with long tails.** Partly buried or too high. Match where the art has them.
6. **Plates.** In the outfit art the biggest is up by her neck and the rest shrink toward her tail. Ours peak in the middle of her back, as in the turnaround. Follow the outfit art. They also need the art's looped fibers and wrapped edges.
7. **Wool.** The art's fibers are curly loops you can see one by one. Ours is a flat scan.
8. Neck carriage is too low, the crown is too plain, and the slipper is a lump.

## How she is built

`art/estela.py` sculpts and paints her, `art/workshop.py` and `art/kit.py` are its tools, `art/couture.py` and `art/estela_dress.py` make the gown in Blender's cloth simulation. They write `models/estela/`. Shaders: `stuffed`, `fuzz`, `net`, `gauze`, `sheer`, `ribbon`, `fleece`, `sequin`. Python packages are in `art/requirements.txt`; `bpy` needs Python 3.13.

- `python art/estela.py 1024` is the quick coarse build, `python art/estela.py` the full one. `python art/estela_dress.py bell bow0 crown0` builds the gown as drawn.
- After a build: `godot --path . --import`.
- The two poses: `godot --path . --resolution 1024x1152 --fixed-fps 12 --script res://tools/outfit_pair.gd -- <folder> fine`
- Every mood and sound: `godot --path . --resolution 480x480 --fixed-fps 24 --script res://tools/face_sheet.gd -- estela <picture.png> -24`
- In the play set, moving: `godot --path . --resolution 1280x720 --fixed-fps 24 --script res://tools/estela_reel.gd -- <folder> twirl 12`

## What the game needs to stay true

- Bone names: hips, chest, neck1, neck2, head, jaw, tail1 to tail4, leg_fl, leg_fr, leg_bl, leg_br, plate0 to plate7, lid_l/r, under_l/r, brow_l/r, brow_in_l/r, brow_out_l/r, and skirt_a0…, skirt_b0… in the gown. `estela.holder("tail4")`, `estela.skeleton`, `gown` and `dress(look)` are used elsewhere.
- Files `models/estela/estela.glb` and `estela_dress_{bell,slim,bow0,bow1,bow2,crown0,crown1,crown2}.glb`. If you run out of time, finish bell, bow0 and crown0; the rest can follow.
- Face shapes and moods stay named as in `scripts/face_rig.gd`. Add more if you want them. At rest her mouth is fully closed.
- Her feet stay on the floor, she faces -Z and stays about the same size. The gown still has to swing and flare (`scripts/skirt.gd`).
- Friendly, never scary. Keep googly eyes, stitches and visible felt. She is 15: keep everything wholesome.
- Aim for at most 400,000 triangles in the gown and 60,000 in her body. Lighter phone versions come later.

## How to work

Build, render, put the picture beside the art, be harsh, fix the biggest difference, repeat. Commit after every real improvement so that nothing is lost if your usage runs out. Keep your latest side by side in `review/estela/astra/`, and end with a short `review/estela/astra/NOTES.md`: what you changed, what still differs, what you would do next.

## Proportions first (newest, replaces the plate order in point 6 above)

Pat: "Estela still isn't there. proportions are off and the muzzle isn't right. it's getting closer each time". The turnaround rules her proportions. The plain body comes before the gown.

- **Overlay:** `python tools/estela_overlay.py <picture.png>` lays her outline over the turnaround in all four views and prints the overlap. It is in her bind pose, mouth shut, with no perspective, at the drawing's own scale: one drawing pixel is 0.00155 × 1.28 game units, and the floor is at pixel 866. The drawing has perspective and an open jaw, so 1.00 is out of reach. Look at the outline more than the number. The three-quarter angle is a guess.
- **In the game's light:** `godot --path . --resolution 800x670 --fixed-fps 24 --script res://tools/turnaround.gd -- <folder>`, then `python tools/turnaround_board.py <folder> <picture>` lines up the four views under the drawing.
- **Done:** the body now takes its top, bottom and width straight from the traced drawing (`Loaf` in `art/estela.py`). The old one swelled past its own table, which gave her the barrel and hid her neck. Plates follow the turnaround. The head is smaller, lower and longer, and the eyes sit farther back.
- **Yours, in this order:**
  1. The head from the side: one soft wedge that flows out of the neck, with the eye balls on top and bulging above it. Ours is upright, with a flat back and a knob behind the eyes, and the open jaw hangs like a flap.
  1. The muzzle from the front. The smile still ends in two sharp points as wide as the head. In the art it ends inside the face, in a dimple, with a soft cheek round each end, and the snout is a round bulb in front of them. The nose is still boxy from the side.
  2. O and OO. The wool streaks and the smile crease stays. The lips should gather forward into a rounded tube.
  3. Brows sit a bit low and crowded between the eyes.
  4. From behind, her cream belly ends in a hard wide V. In the art it is a small soft curve under the tail.
- The plates are cupped like petals (`cup` in `slab`), so they never turn fully edge-on. The dark patches sit at the hip only, as in the turnaround.
- The gown, bows and crowns are refitted to this body. If you move the head, rebuild the crowns. If you move the eyes, change `add_eye` in `scripts/estela.gd` too.

## Since your first pass

- **Wool and plates are done, so build on them.** `looped(...)` in `art/estela.py` lays the curls: `fine` and `bold` are how many, and each layer gives loop size and thickness. The plates lean out in two rows. The small bows on the plates are part of `bow0` to `bow2`.
- **Bake the face at rest.** The cheeks are painted on the open mouth and then stretched shut, so the curls turn into streaks there. Make the closed smile the sculpted shape and the open mouths the face shapes, or paint the wool from the rest position.
- The bold curls sit in the fuzz channel above 0.75, and `shaders/fuzz.gdshader` lifts them off the surface.
