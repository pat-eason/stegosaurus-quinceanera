## Could she scare a child?

| Part | Up close | In dim light |
| --- | --- | --- |
| Face | No. The raised inner brows make her look worried. | No. The round eyes and pink cheeks still look gentle. |
| Teeth | Yes. The rows nearly meet and one lower tooth hangs loose at the corner. | Yes. The pale teeth stand out against the dark mouth like a clenched bite. |
| Claws | No. The fingers and toes end in blunt felt nubs. | No. The gown hides the feet and the little hands barely show. |

## Proportions against the art

Most lengths match. The biggest difference is the smile. The chin below the teeth is twice as deep. The tongue nearly disappears.

These are shares of crown-to-sole height. I used 489 px in front, 482 px in back and 959 px in the flats (1.444 m). The cutoff is 5% of each art measure.

| Part | Art | Ours | Change |
| --- | ---: | ---: | --- |
| Eye diameter / pupil spacing | 7.2% / 8.2% | 6.5% / 9.3% | Grow 11% / bring 12% closer |
| Crown to pupil | 8.5% | 7.7% | Lower 12 mm |
| Muzzle roof to upper lip | 17.2% | 15.8% | Deepen 9% |
| Smile corner to corner | 23.3% | 21.7% | Widen 7% |
| Centre tooth gap / lower tooth bases to chin | 3.7% / 4.1% | 1.5% / 8.5% | Open 32 mm / halve the chin |
| Neck pinch from behind / widest torso in front | 23.4% / 44.8% | 26.3% / 38.2% | Narrow 11% / widen 17% |
| Shin / foot width in front | 15.5% / 20.4% | 16.7% / 18.1% | Slim 7% / widen 13% |

Head height and width, corner height above the chin and exposed neck length are close. So are belly depth, arm thickness, hip-to-sole length and tail thickness at the thigh.

Nose to eye projects to about 22% in both. The turned side foreshortens the arm, foot and tail. I see no clear case for changing their lengths. The hands sit low in the gown.

Both faces at the same share of her height, art first: `renata-face-art-ours.jpg`.

## Changes in order

Use `art/renata.py` unless noted. One drawing unit is 2.1 mm before export. Smaller Y goes up.

1. **Seat the lower teeth along the smile.** Ours are a flat row that floats above the lip, with two strays on top. In the art five on each side sit in the lip and climb both sides of the grin to the corners. In `w.teeth(jaw_shape, …)`, use five pairs from 55 mm wide at the centre to 32 mm at the corners, about 30 mm showing. Use `w.tooth` to sink each root 4 mm into the curved `jaw_scoop` rim. Drop the 12 mm horizontal inset. The saved mesh has four pairs and the script three, so export again before judging.

2. **Show the tongue.** In `scripts/renata.gd` → `pose()`, open the jaw from 0° to 6° down at `smile = 0.4`. Down is negative X here, so that is −0.10 rad. Keep the pout. When she talks (`mouth = 1`), the cream of her neck shows inside her mouth (`open-mouths.jpg`, right). Line the throat with `MOUTH` down to there. Move `TONGUE` from `q(132,397)` to `q(115,386)`, 36 mm forward and 23 mm up.

3. **Space the upper teeth.** In `w.teeth(head_shape, …)`, cut seven pairs to five. Widen the round pegs from 40–30 to 58–38 mm, centre to edge. Increase `spread` from 1.06 to 1.12.

4. **Curve the smile into the cheek.** Lift the `head_shape` cut at `Z(165,192)` from `Y(344,356)` to `Y(334,320)`. Tuck the jaw ledge under the cheek. In `jaw_shape`, narrow `R(92,95)` to `R(84,85)`. Lift the chin from `Y(430,436,428)` to `Y(416,418,414)`.

5. **Widen the smile.** In `snout` at `Z(160,210)`, widen `R(94,96)` to `R(101,103)`. Drop the front edge from `Y(344,350,351)` to `Y(352,358,359)`. Lower the first three points of `lip` and the `head_shape` cut by the same 8 units.

6. **Rest the eyes on the muzzle.** Move `EYE` down and in from `q(180,230,30*s)` to `q(180,235,27*s)`. Grow `23.5*K` to `26*K`. Match side offset, height and radius in `scripts/renata.gd` → `add_eye` from `(0.0649,1.3302,0.0508)` to `(0.0584,1.3194,0.0562)` m. Shorten each brow in `b = Chain`. Pull the outer tip up and in from `(184,214,58,4.0)` to `(184,208,52,4.0)`.

7. **Narrow the neck, fill out the sides and broaden the feet.** In `Torso.__call__`, change sideways scale from 1.00 to 0.89 at `sock` row `(247,430)` and 1.17 at `(288,558)`. Blend back to 1.00 by `(456,545)`. Keep the depth. In `leg`, slim the last two radii from 55 and 54 to 51 and 50. In `leg_shape`, widen `R(60,33,76)` to `R(68,33,76)`.

8. **Round the bell and calm the collar.** In the art the skirt is almost as wide as she is tall (96%). Ours is 78%. In `art/renata_dress.py` → `t.skirt`, widen each side from 0.47 to 0.60 m and raise `reach` from `0.44 + 0.06*b` to `0.55 + 0.07*b` m. At her neck, cut the wave in `Tailor.ruff` from 0.024 to 0.010 m for this collar only, so the spikes become soft gathers.

9. **Clear the sash.** In `scripts/renata.gd` → `pose()`, shift both `arm%d_1` bones from rest 45 mm up and 40 mm forward in the gown. Let the sleeves and candle follow.

10. **Deepen the raspberry red.** Cool `RED` from `ab3237` to `982d40`. In `body_cloth`, widen the back stripes by 20%. Change `1.5 * half` to `1.8 * half` for the first four `bars`. Keep the tail taper.
