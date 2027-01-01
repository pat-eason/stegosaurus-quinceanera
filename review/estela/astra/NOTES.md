# Estela · Head review · 1 January 2027

[Open profile](side-art-vs-model.jpg) · [Rest](rest-art-vs-model.jpg) · [Muzzle and vowels](muzzle-art-vs-model.jpg) · [Talking](face-art-vs-model.jpg) · [Moods and sounds](faces.jpg)

[Turnaround](turnaround-art-vs-model.jpg) · [Model outline in blue](overlay.jpg) · [Neutral views](neutral.png) · [Measurements](PROPORTIONS.md)

## Newest pass

I lowered the dome and reshaped the bridge, nose and back of the skull into a wedge. The lids sweep back over the sides of the eyes when open. The brows still lift separately. The eye centres and size are unchanged. The nostril dimples follow the new slope.

The closed smile turns up into the cheeks. The lower lip comes forward to meet the snout and the cheeks move back when she opens her mouth. O, OO and startled gather the lips into a roll, with a hollow on either side of the muzzle. The cream climbs round the lower lip. The tongue sits behind the dark red opening in OO.

I reseated the three crowns on the lower forehead. The body, plates, bows and gown keep their previous shapes.

## What still differs

- The turnaround shows a bare eye against the paper. Our brow and forehead break that silhouette. The side of the eye still tapers towards the back. The model shows more daylight above the tongue and less red lining along the jaw.
- At 50° the lower lip meets the nose more closely. The seam is still straighter near the cheek and the chin looks heavier than the drawing. From the front the eyes look smaller against the cheeks.
- The rounded openings are more circular and regular than the drawn ones. The lower roll is easier to see on O than OO.

Next I would work on the lid contour in profile and the last third of the turned smile. The drawing has a little fold of felt over the corner.

## Reading the sheets

Art is above the game render. The open profile uses the turnaround camera and the delighted pose. The blue overlay shows the closed bind pose without perspective. The close-ups compare rest head-on, rest at −50°, small talk, A, O and OO. The mood sheet is at −24°.

| First | Second | Third | Fourth |
|---|---|---|---|
| Rest | Happy | Apologetic | Embarrassed |
| Hopeful | Delighted | Startled | Sad |
| Laughing | Cross | MM | FV |
| EE | A | O | OO |

## Checks

The full build used the 3072 px atlas. After checking the enlarged profile, I tucked the felt beneath the eyes and shifted the lining behind the tongue. I re-exported the face and blend shapes on the same triangles and UVs, keeping the full bake. The non-head cloth positions and skin weights agree with `ce82a97` within 0.00000006 game units and 0.00000003 weight respectively. Only stitches bound to the head moved.

After Godot import, `tools/estela_smile.py` found **zero escapes out of 1,095,264 rays per closed pose** in bind, rest, happy and MM. Lifting the lips let 17,804 through. The separate tongue check found zero underside escapes in the poses and sampled speech transitions. I checked every mood and sound, the small consonant, the turned vowels and all three crowns. Godot still reports two leaked objects and one resource in use when the capture scripts exit.

One coarse atlas flagged the outside of the lip as red. The two sampled points were on rings 5.67 and 6.17, outside the lining that ends at 3.6. Checking the lining and tongue vertices directly gave zero escapes out of 686,592 rays per closed pose.

The plain model has 109,413 triangles, including 29,680 in the face mesh and 12,154 in the thread. This remains 49,413 above the handoff target.

## Earlier passes

The fan at `ce82a97` sets the plate angles. The preceding face pass added the brow arches, cheek pads, recessed nostrils and a second wool layout for rounded speech. The closed smile is the base mesh. The jaw joint and the opening shape share the movement.
