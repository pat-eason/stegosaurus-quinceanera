## Could she scare a child?

| Part | Up close | In dim light |
| --- | --- | --- |
| Face | No. Round eyes and a pink tongue give her a delighted grin. | No. Her eyes still catch the light and her smile stays open. |
| Teeth | No. The cream marks on her lip are stitches. | No. The thread fades into the lip without leaving sharp points. |
| Claws | No. Each toe ends in a round wool pad. | No. The pale toes still look blunt against the floor. |

## Changes in order of importance

1. **Back plates** — `art/estela.py`, `PLATES`. Tuck the three pairs toward the spine. Cut `lean` (0.56, 0.46, 0.33) by 40% and outward `aim_[0]` (0.62, 0.62, 0.60) by 25%. At 915 increase `slab` thickness from 0.0165 to 0.032 m so the crest looks stuffed from the front.

2. **Eyes** — `art/estela.py`, `EYE`. Move up and in, `q(238, 446, 94*s)` → `q(238, 436, 89*s)`. Enlarge `54*K` → `57*K`. Match the sockets in `scripts/estela.gd`, `_ready()`, `add_eye` (meters). X ±0.1176 → ±0.1113, Y 0.997 → 1.0092, radius 0.0676 → 0.0713.

3. **Smile** — `art/estela.py`, `jaw_shape`. Round the square chin into a U. Lower `snoutish` power 16%, from 2.15 to 1.80. Keep the open grin.

4. **Flank** — `art/estela.py`, `w.patch` at `q(690, 600, 60)`. Swap the bright CALICO box (0.104 × 0.116 m) for a sewn SPOT oval (0.090 × 0.100 m). Keep the gingham and buttons.

5. **Skirt front** — `art/estela_dress.py`. Close the gap under her chest. Set the first `waistline` turn from 0.2 to 0 and `t.cut` opening from `(0.36, 0.78)` to `(-0.10, 0)`. Shorten `t.skirt` front reach from 0.56 to 0.245 m behind the forelegs. Blend back to the original reach by `b=0.25`.

6. **Fullness** — `art/estela_dress.py`, `t.skirt`. Widen each side 0.11 m. Change `width` from `0.44 + 0.06*b` to `0.55 + 0.06*b`.

7. **Sash** — `art/estela_dress.py`, `waistline`. Bring the shoulder anchors forward at `k=0.40` and `0.80` (628 → 548 and 640 → 570). Gather both cords into each flower. Push anchor `c` outward 0.030 → 0.075 m. Enlarge shoulder `t.flower` 0.048 → 0.064 m.

8. **Layers** — `art/tailor.py`, `Tailor.skirt`, Estela only. Replace outer ROSE satin at indices 2 and 4 with uncorded NET tulle. Raise each GOLD fold valley 0.035 m for scallops. In `art/estela_dress.py`, shift `GOLD` from orange `#e2882c` to mustard `#dda536`.

9. **Plate bows** — `art/estela_dress.py`, `t.bowtie`. Pin loops flat. Replace `face * side` with the knot’s signed plate normal. Shrink bows 20% and shorten `tails` from 1.0 to 0.80. At 915 alone move the knot outward 0.021 → 0.032 m.

10. **Crown** — `art/estela_dress.py`, `t.crown`. Clear the raised eyes. Slide the base back and down from `q(268, 452)` to `q(328, 486)`. Reduce radius 0.066 → 0.050 m.

For the shaders: The gold fabric shines like satin. The pink net loses its fine mesh against the lining.
