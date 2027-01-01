# Estela · Plain shape review · 1 January 2027

[Turnaround](turnaround-art-vs-model.jpg) · [Art outline in blue](overlay.jpg) · [Neutral views](neutral.png) · [Measurements](PROPORTIONS.md)

[Rest](rest-art-vs-model.jpg) · [Muzzle and vowels](muzzle-art-vs-model.jpg) · [Talking comparison](face-art-vs-model.jpg) · [All moods and sounds](faces.jpg)

## Newest: brows, smile, snout, cheeks and vowels

Astra's usage ran out after the last of these changes. Claude ran the full build, refitted the crowns, checked the closed smile (no escaped rays in bind, rest, happy and MM) and made the pictures. PROPORTIONS.md and neutral.png still show the build before this one (7b33c8f). In the face sheets the second column is now turned 50 degrees, closer to the drawn head than the old 24.

Better: the brows sit on a domed forehead, clear of the eyes, so she looks happy at rest. The cheeks are wider and round. The nostrils are two soft dimples. The snout stays thick as the jaw opens. O and OO sit higher, have a clean edge at an angle, and the wool no longer streaks.

Still different from the art, worst first:

1. From the side the forehead stands upright behind the eyes again, so the head is no longer one wedge, and the snout is a blunt block with a dip between it and the eyes.
2. The resting smile still dips in the middle and flattens before the corners. The art's is one even curve.
3. Turned 50 degrees, the lower jaw is a separate flat step under the snout. In the art the lips meet in one soft roll and the corner tucks under the cheek.
4. The eyes look a little small in the wider face.
5. In OO the tongue fills the opening. In the art it is dark red.

## What changed in the pass before

The snout slopes down from the eyes and the back of the skull flows into the neck. The brows sit on a lower shelf. The eyeballs stayed at their existing centres. The underside of the tail now ends in a shallow cream arc.

I sculpted and painted the closed smile, with a raised muzzle, recessed nostrils and a thicker chin. The jaw bone and opening shapes share the movement. O, OO and startled gather the lip loops forward. A mask on the moving muzzle fades the shadow of the closed smile as the cheeks unfold. The wool recipe is unchanged.

The full-resolution checkpoint is `e7dc574`. I reused its baked surfaces for the speech shapes. The crowns follow the new forehead slope. I fitted the bow knots to the plates and cloth. The gown, plates, patches, spikes and eye rig keep their incoming designs.

## How to read the sheets

The drawing is above the game render. The face comparisons use equal eye diameters. The talking sheet runs from rest and −24° through small talk, A, O and OO. The rest sheet also compares the same −24° pose with the expression sheet and the closed profile with the open turnaround.

| First | Second | Third | Fourth |
|---|---|---|---|
| Rest | Happy | Apologetic | Embarrassed |
| Hopeful | Delighted | Startled | Sad |
| Laughing | Cross | MM | FV |
| EE | A | O | OO |

## Where it still differs

- The open chin is about 2 px high and the head is about 1 px longer than drawn. The forehead still rises 6 px above the drawn eye before adding brows. The brows give her a heavier profile when raised.
- The cheek span is 3.06 eyes against 3.73 on the face sheet. The smile corners still turn up more sharply, and the cream chin looks deeper at the sides. The drawn head turns farther than our −24° view.
- Some curls still stretch out from the mouth in the turned O and OO. The lip edge can look ragged on the far side. The next face adjustment would put more loops around that turn and round the cheek into the corner.
- The trunk is about 14 px narrower from the front. Three-quarter is the weakest match. The tail projects too short and the feet and plate tips diverge. Camera angle and perspective contribute to these offsets.

## Checks

The imported model passed `tools/estela_smile.py` with zero escaped rays out of 973,728 per closed pose in bind, rest, happy and MM. The lifted lips let 25,772 rays through. I checked all 16 faces, small talk, both turned vowels, startled and all three crown fits. The capture scripts still report two leaked objects and one resource in use at exit.

The plain model totals 105,382 triangles, including 25,648 for the face and 12,154 for thread. That is 45,382 over the handoff target.
