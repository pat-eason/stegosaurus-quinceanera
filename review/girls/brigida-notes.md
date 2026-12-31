## Fix first: her jaw opens the wrong way

When she talks, her chin swings up through her face (`brigida-jaw-bug.jpg`, at rest and with `mouth = 1`). This could scare a child, and it is worse than anything in the table below. On this skeleton negative X opens the jaw, as in the other three girls' scripts. `scripts/brigida.gd` uses positive X in every `aim("jaw", …)` and in the last `turn("jaw", …)`. Flip the sign of X in all of them, for chatting, chewing, cheering and sorry. Then lower the talking amount from 0.8 to about 0.5, like Estela.

## Could she scare a child?

| Part | Up close | In dim light |
|---|---|---|
| Face | No. The droopy lids and pink tongue make her look half asleep mid-laugh. | No. Her eyes lose their glints, but the low outer corners still look sleepy. |
| Teeth | No. The little cream marks on her lip are stitches. | No. The stitches fade to dots and nothing projects into the open mouth. |
| Claws | No. Her cream wool toes have round ends. | No. The sneakers cover her front toes and the skirt hides the back feet. |

## Proportions against the art

Most measurements match within 5%. Her head is about as wide as the drawing. The extra height is in the chin.

Crown to sole is about 645 px in the art and 960 px in the flats (1200 × 1.762 / 2.202). The table shows shares of that height where we differ from the art by more than 5%.

| Part | Art | Ours | Change |
|---|---:|---:|---|
| Head, crown to chin | 17.2% | 18.5% | Trim chin 12 px |
| Blue muzzle depth, bridge to lip | 6.2% | 5.2% | Raise bridge 10 px |
| Eye diameter including lid | 5.9% | 7.2% | Reduce 18% |
| Eye centre below crown, both sides averaged | 5.4% | 5.8% | Raise 4 px |
| Red mouth, corner to corner | 9.6% | 11.7% | Narrow 18% |
| Corners above the low point of the red | 3.5% | 3.1% | Lift 4 px |
| Bare foot across the toes | 12.0% | 11.0% | Widen 9% |
| Wool toe height | 3.7% | 4.3% | Shorten 14% |

Pixel changes refer to the flats. I used front and back for widths and heights. Keep the eye spacing, neck length and girth, body width and belly depth. Both pairs of legs match in thickness and length from stitched arch to sole.

The side drawing turns toward us. Nose to eye midpoint, heel to toe and hip to tail tip look close within that uncertainty. Tail thickness also matches halfway to the tip.

Both faces at the same share of her height, art first: `brigida-face-art-ours.jpg`.

## Changes in order

Unmarked edits are in `art/brigida.py`, before `grow=0.95`. Keep tailoring changes local to Brígida.

1. **Soften the ruff.** The navy points beside the star look like fangs in dim light. In `art/brigida_dress.py` → `t.ruff`, cut folds from `24/21/19/17` to `14/12/11/10`. In `art/tailor.py` → `Tailor.ruff`, reduce the wave from 0.024 to 0.014 m.

2. **Trim the chin and fill the muzzle.** In `jaw_shape`, raise the bottom at `Z(140,190,240)` from `Y(400,412,404)` to `Y(384,392,388)`. In `snout`, raise the bridge at `Z(120,180)` from `Y(238,232)` to `Y(222,216)`. Keep the nose tip still.

3. **Fit smaller eyes a little higher.** In `EYE`, move `q(228,212,62 * s)` to `q(228,206,62 * s)` and cut `51 * K` to `42 * K`. In `scripts/brigida.gd` → `_ready()` → `add_eye`, raise Y from 1.6539 to 1.6606 m and reduce the radius from 0.0567 to 0.0467 m.

4. **Give her broader feet.** In `leg_shape`, widen `R(84,54,92)` to `R(92,54,92)`. Move toe centre `c` forward and down from `q(foot - 14,1662,144)` to `q(foot - 20,1665,144)`. Round `nail` from `(0.029,0.040,0.024)` to `(0.029,0.033,0.030)` m.

5. **Curve the smile.** In `jaw_cloth`, shrink the red oval from `R(90)` to `R(74)` across and `R(100)` to `R(90)` front to back. In the `head` mouth mask, narrow 0.108 to 0.089 m per side. In `jaw_scoop`, lift the rim in a smooth U from zero at centre to 0.018 m at ±0.087 m. In the art the cream lip climbs into the cheeks, about 0.055 m from low point to corner. Ours climbs 0.037 m. Fade to zero by `Z(260)`.

6. **Show more eye under the lids.** In `scripts/brigida.gd`, reduce `sleepy` from 0.34 to 0.27. In `_ready()` → `eye.add_lid`, change `-0.20 * side` to `-0.44 * side`. Drop the outer ends another 14°.

7. **Round the cheeks into the neck.** In `head_shape`, fill each cheek from `R(34,46,40)` to `R(37,52,45)`. Widen the last two `nape` radii from `80/73` to `84/76`. Taper the first two `sock` radii from `70/73` to `80/71` so both meet near 76 at `Y(385)`.

8. **Lighten the blue felt.** In `BLUE` → `felt`, shift the base and shadow toward lavender from `637ba3/495f89` to `8086ae/60688f`. Lift the pale strands from `aab8cc` to `d6d5e8`.

9. **Bring the clouds forward.** In the body `w.patch` loop, move `(352,560)` to `(320,560)` and `(384,785)` to `(345,785)`.

10. **Fan out the skirt.** In `art/brigida_dress.py` → `t.skirt`, widen `0.44 + 0.08 * b` to `0.60 + 0.08 * b` and cut five tiers to three. In `art/tailor.py` → `Tailor.skirt` → `ruffle`, split each decorated ring into 14 navy and lilac tulle panels with 15% overlap. Lift their edges from `d1` to `d1 - 0.060` m. Run `fancy` along the curves.
