# Branding for the three dinosaur social apps

Stegosaurus Quinceañera is a cozy, goofy game about felt puppet dinosaurs planning their quinceañeras. Inside the game the dinosaurs use three phone apps. Each one is a parody, and a player should get the joke in one second. Each needs its own brand that looks sewn by hand in the game's world.

Look at `refs/` first: `game-logo.png` and `game-icons.png` set the finish to match, `felt-style.jpg` shows the cloth, buttons and mismatched googly eyes.

## Rules for everything

- Cut from thick felt and sewn: fuzzy edges, whip or running stitches in cream thread, a pale top edge, a darker side, light from above. Real cloth, never plastic, glass, neon or a colour gradient.
- Few shapes, big shapes. Every mark must read at 32 px, so two to four felt shapes and at most one pair of googly eyes.
- It is an original brand. Do NOT copy or trace the real apps:
  - no rounded-square camera outline with a circle and dot, and no purple-to-orange blend;
  - no lone lowercase "f", white on blue;
  - no music note, and no doubled cyan and red edges.
- The parody comes from the name, the job the app does and the dinosaur joke, not from borrowed logos.
- Spell each name exactly: **Extinctagram**, **Facebones**, **TriceraTok** (capital T twice). Check every letter.
- Lettering is chunky cut felt, friendly and wide open inside the letters. Each app has its own letter personality. No taglines in the artwork.
- No humans. Nothing scary or gory: bones are clean, smiling and toy-like.

## The brands

### 1. Extinctagram: photos, used by the birthday girls
- **Joke:** the last photo before the meteor. Stories don't expire, they go extinct.
- **Mark:** a chubby felt dinosaur egg that is also a camera: one big googly eye is the lens, a small button is the shutter, and a little marigold meteor streaks past the top corner as the flash. The egg shape is the outline.
- **Colours:** rosa `#b91d62` and grape `#5b3788` cloth, marigold `#ffb52b` meteor, milk `#fff3dc` thread.
- **Letters:** bouncy and a bit vain. The dot of the "i" is the meteor.

### 2. Facebones: the relatives
- **Joke:** you don't add friends, you dig them up. Your aunts are all on it.
- **Mark:** a happy fossil face, front on: round cream dinosaur skull, mismatched googly eyes behind a tía's reading glasses, and a dog-bone smile. NOT a triceratops: no horns and no frill.
- **Colours:** worn denim patch `#3f6f95` with `#2b4d6b`, milk bone, tomato `#ad2a21` glasses.
- **Letters:** sturdy, plain and slightly crooked, like a church bulletin. The two "o/e" bowls stay plain; one letter stem may be a bone.

### 3. TriceraTok: short videos
- **Joke:** three horns, and every dance is a stampede.
- **Mark:** a triceratops head, front on, mid-dance and tilted: three cream horns, a scalloped frill in patchwork, tongue out, and a beak shaped like a play triangle.
- **Colours:** jade `#14625a` head, marigold and petal `#f7b3c8` frill scallops, ink `#3a1733` ground.
- **Letters:** jumping up and down on the baseline as if stomping. The "T"s may wear little horns.

## What to paint, for each app

| File in `masters/` | What | Size |
| --- | --- | --- |
| `<app>-wordmark.png` | The name in felt letters on a felt backing patch that hugs them, one line, edge to edge | about 2000 px wide |
| `<app>-mark.png` | The mark alone, centred, filling the frame, no backing square | 1024 px square |
| `<app>-ground.png` | A flat square of that app's ground cloth, filling the frame, plain in the middle, a stitched line near the edge | 1024 px square |
| `<app>-icons.png` | Six special buttons, 3 columns by 2 rows (below) | 1536 x 1024 px |

`<app>` is `extinctagram`, `facebones` or `triceratok`.

Also one shared sheet, `common-icons.png`, 4 columns by 4 rows, 2048 px square, in this order:

| | | | |
| --- | --- | --- | --- |
| home (a cave) | search (a digging trowel) | post (a plus made of two bones) | profile (a cracked egg with googly eyes) |
| stomp (three-toed footprint, cream with ink edge) | stomped (the same footprint, rosa) | roar (a speech bubble with teeth along the bottom) | share (a curved arrow that ends in a dinosaur tail tip) |
| join the herd (two footprints and a small plus) | in the herd (two footprints and a check mark) | fossilize, which means save (a spiral ammonite) | more (three round pebbles) |
| play (a play triangle with a tiny horn) | pause (two upright bones) | sound (a horn blowing, two sound arcs) | message (a paper pterodactyl, flying) |

Special buttons, in reading order:

- **Extinctagram:** story, called an "Extinction" (an egg with a ring of stitches), old story (the same egg, grey and cracked), camera (the egg camera), flash (the meteor), graze, which means search (a leaf with a bite out of it), filter (a drop of amber with a tiny bug)
- **Facebones:** throw a bone, which means like (a bone, cream), bone thrown (the same bone, tomato), grumble, which means comment (a speech bubble with a wavy frown), dig up, which means add (a trowel lifting a bone), bury, which means remove (a bone half under a mound), family (three small skulls close together)
- **TriceraTok:** horn, which means like (one curved horn, cream), horned (the same horn, marigold), bellow, which means comment (a wide open beak), headbutt, which means reply (two triceratops heads bumping), stampede, which means follow (three footprints in a rising row), interview (a wooden spoon held up as a microphone)

Icon sheets: every icon in the exact middle of its own equal cell, the same visual size, with a wide empty margin and nothing crossing a cell edge. No grid lines, labels or letters. Each has a dark ink felt edge so it reads on cream and on pink. Skip whip stitches here: they eat the outline when small.

**Background:** true transparency if you can. If not, one perfectly flat `#00ff00` with no shadow on it, and no green in the art.

## Critique before you hand over

Shrink the marks to 32 px and the icons to 40 px, on `#fff3dc` and on `#f7b3c8`. Then ask:
1. Can you tell what it is, and is it funny?
2. Would a stranger name the app being parodied from the name and mark together?
3. Would a lawyer for the real app complain about the drawing? If so, change it.
4. Is every letter right?
5. Do the three look like one family, but not like each other?

Repaint whatever fails, up to twice each, and write what you changed and why in `CRITIQUE.md`.
