# Estela · Face pass

[Resting face](rest-art-vs-model.jpg) · [Face comparisons](face-art-vs-model.jpg) · [All moods and sounds](faces.jpg) · [Neutral views](neutral.png) · [Measurements](PROPORTIONS.md)

The comparison uses one eye diameter as the scale. The top row is the art. The lower row is the imported puppet in Godot. Read left to right for rest from the front, rest at −24°, small talk, open A, O and OO.

## What changed

- The head has continuous loops from the mouth lining over the rolled lips, around the cheek pads and up over the forehead. Both lips settle on the same smile curve. The jaw bone carries the chin and the opening shape accounts for its rotation.
- The eyes face forward. The felt lids overlap in a blink, with a dark curved edge on the upper lid. The pupils keep contact with the globe as they shrink. The cheek colour fades out under each eye.
- Opening the mouth reveals a burgundy lining and a pink tongue with a centre fold. The tongue withdraws for MM and FV. O and OO gather the corners and push the lips forward. A smile lifts the cheeks and lower lids. Speech accents raise the brows. Apologetic, sad and cross draw two folds between them.
- The neutral throat slope and hind legs now follow the turnaround. Only the outfit poses lift the neck. All three crowns were fitted to the new forehead. The skirt, sash, bows, plate design and wool are unchanged.

## Reading the face sheet

Read across each row. The small consonant shape is also in the third column of the comparison.

| First | Second | Third | Fourth |
|---|---|---|---|
| Rest | Happy | Apologetic | Embarrassed |
| Hopeful | Delighted | Startled | Sad |
| Laughing | Cross | MM | FV |
| EE | A | O | OO |

## Checks

Run `.venv-art/bin/python tools/estela_smile.py` after a rebuild. It samples the dyed lining and tongue of the exported mesh, firing rays in all directions. A lifted lip serves as the open control.

I checked both outfit poses, two angles on each crown and six low angles on rest, MM, O and OO. I also checked two talking sequences and a twirl in the play set. A separate 72-frame test followed the jaw, brows, cheeks, lower lids and furrows through happy, embarrassed and apologetic speech.

Godot completed the import and renders. The capture scripts still log two leaked objects and one resource in use at exit, as they did before the sculpt.

## What still differs

The reference smile disappears into a deeper dimple and has a narrower rolled border. The last build softens the edge where cream meets green. O and OO pull the mapped fibres toward the lips, especially in a turned view. The paper backdrop, studio light and the plates behind her head also differ. I used the talking sheet for the face only.

The bare export has 105,475 triangles, including 25,648 in the face and 12,250 in thread. It exceeds the 60,000 target. I reduced the body, legs, nails and tail spike mesh densities while keeping the plate geometry and the close-up facial loops. The new head is a separate piece overlapping the neck, so test the join again if the range of neck motion increases.

## Supervisor's check of the final build

Astra's usage ran out during the last full build (softer cream edge, rounder cheek end, smaller gap for small talk). Claude finished that build, reran the smile test (no escaped rays at rest, happy or MM) and made these pictures from it. Compared with the art, the largest differences left are:

1. The muzzle is wide and flat, so she looks a little like a frog. The art's snout is a round bulb that pushes forward and stands apart from the cheeks.
2. The chin is a thin band. The art's is a fuller, rounder cream cushion below the smile.
3. The head narrows to a point at the top. The art's stays broad and round up to the brows.
4. The nostrils look drilled. The art's are larger, soft-edged dimples, higher on the snout.
5. At an angle the far cheek sticks out past the snout.
6. The nap is short straight fur, not curly loops.

## Next

Start the gown pass at the shoulders. Bring the two front edges round the chest into the flower and ribbon, then check that the raised forefoot clears the gathers during a turn. Revisit the plate order, the tail bow, cloth weight and curly wool in their own passes. Recover more triangles from repeated stitches and plate interiors before reducing the facial loops.
