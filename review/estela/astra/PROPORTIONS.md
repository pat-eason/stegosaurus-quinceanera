# Estela’s proportions

**1 January 2027 · Head profile, resting smile and rounded vowels**

- [Turnaround](../art/estela-turnaround.png) shows her bare side, front, rear and three-quarter views, with an open smile and four tail spikes.
- [Outfit](../art/estela-outfit.png) shows the raised forefoot, loose slipper, crown, layered gown and the plate sequence to sculpt.
- [Rest and talking](../art/estela-rest-and-talking.png) shows a closed smile, profile and graded openings from a lip gap to rounded speech shapes. Face only.
- [Expressions](../art/estela-expressions.png) shows brow, lid, cheek and mouth changes from a shy blush to closed-eye laughter. Face only.

**Use the turnaround for the body and plates.** The fifth plate is tallest. The outfit measurements below document a separate pose and costume.

![Bare model in neutral side, front and rear orthographic views at one scale](neutral.png)

I read the four 2048 × 1152 PNGs with Python, located edges by colour and brightness changes, then checked the endpoints on enlarged crops with a grid and measurement marks. Coordinates start at the upper left. Spans are endpoint differences. Allow about 1–3 px at clear felt edges and more at hidden seams. Three decimals make comparisons repeatable. **Difference** is model minus art using the displayed shares. A positive value means larger, steeper or farther toward the tail.

## Turnaround body

**L = 755 px = 1.000** from the front edge of the green nose to the last green felt under the tail spikes, measured horizontally. I excluded the ivory spikes, stray fibres and floor shadow. The near soles meet the floor at y≈868, midway between the two contact heights.

Side height is 601 px. Front height is 596 px from the plate at y272 to the soles at y868. For every front measurement I used **(front pixels / 596) × (601 / 755)**. Pixels below are the original counts. The flat model cameras have one scale, so the same correction there is 1.

| measure | pixels | share | how measured | model | difference |
|---|---:|---:|---|---:|---:|
| Nose to tail | 755 | 1.000 | Side x21–776 | 1.000 | +0.000 |
| Overall height | 601 | 0.796 | Highest coral rim y267 to floor | 0.778 | -0.018 |
| Back height | 475 | 0.629 | Green crest near x440, y393 to floor, excluding plates | 0.618 | -0.011 |
| Belly clearance | 130 | 0.172 | Lowest cream edge between legs near x342, y738 to floor | 0.166 | -0.006 |
| Head length | 147 | 0.195 | Nose x21 to nape x168 at y500, about ¾ eye diameter below eye centre | 0.190 | -0.005 |
| Head height | 151 | 0.200 | Top of near eye y438 to bottom of chin y589. Model includes its higher forehead | 0.189 | -0.011 |
| Head width | 135 | 0.180 | Front outer eye rims x881–1016. Cheeks merge into shoulders, so this is the visible head span | 0.249 | +0.069 |
| Muzzle width | 121 | 0.162 | Front upper lip across x889–1010 at y486, excluding jaw. Model samples the first 0.10 L and cuts off the jaw one diameter below the eye centres | 0.236 | +0.074 |
| Eye diameter | 51 | 0.068 | Front mean of 50 and 52 across the white globes, including pupils | 0.067 | -0.001 |
| Eye spacing | 84.9 | 0.113 | Front globe centres (906,440) and (990,428), straight-line distance including the tilt | 0.110 | -0.003 |
| Neck width | 97.6 | 0.129 | Side diagonal (114,594) to (183,525), 45° across throat and nape. Line crosses the nose vertical 0.24 L above floor | 0.124 | -0.005 |
| Neck angle | 45 run, 52 rise | 49.1° | Throat rises toward nose from (172,661) to (127,609), 0.20 to 0.14 L. Angle above horizontal | 48.9° | -0.2° |
| Front leg width | 83 | 0.110 | Near shaft x234–317 at y755, 0.15 L above floor | 0.107 | -0.003 |
| Front leg length | 234 | 0.310 | Top of stitched arch y634 to floor, including foot | 0.302 | -0.008 |
| Hind leg width | 103 | 0.136 | Near shaft x475–578 at y755, excluding far leg | 0.131 | -0.005 |
| Hind leg length | 318 | 0.421 | Top of hip arch y550 to floor, including foot | 0.410 | -0.011 |
| Body width | 268 | 0.358 | Front flanks x828–1096 near y631, above the leg arches | 0.332 | -0.026 |
| Tail length | 210 | 0.278 | Hind leg’s rear junction with underside near x566 to x776. Horizontal, root approximate | 0.284 | +0.006 |

## Reading the outlines

[Open profile](side-art-vs-model.jpg) · [Turnaround in game light](turnaround-art-vs-model.jpg) · [Model contour on the art](overlay.jpg) · [Muzzle comparison](muzzle-art-vs-model.jpg)

At the drawing’s scale of 0.001984 game units per pixel, the model is 763.9 px long, 8.9 px longer than the drawing. Its overall height is 594.7 px, green back height 472.1 px, belly clearance 126.8 px and front body width 253.6 px. The head measures 145.1 px long against 147 px. The eyes span 135 px rim to rim and their centres are 84 px apart.

The table compares two different landmarks for head width. The artist’s cheeks merge into the shoulders so the art entry measures across the eyes. The model entry measures the widest points of both cheeks. In the face sheet, which shows the cheek edges, they span about 306 / 82 = 3.73 eye diameters. The model spans 190.2 / 51 = 3.73. The first tenth of the model’s length now includes the forward parts of the cheek pads, which bring the muzzle reading to 180.4 px. The lip seam itself turns into the dimples about 60–64 px either side of centre.

The closed head height excludes brows and lids. The dome peaks at y419.5, about 14 px above the top of the model’s eyeballs at y433.5. The mobile brows add height. The open chin in the delighted pose reaches y587.8 against y589 in the art. These are side projections in drawing pixels. The enlarged comparison uses the game’s slightly oblique camera and the same crop above and below. The blue outline uses an orthographic camera and the closed bind pose. Overlap is 0.886 side, 0.894 front, 0.862 rear and 0.792 three-quarter.

## Rounded speech

I measured the red opening including the tongue in each front view. The art eye spans 82 px. The 480 px game camera projects the 0.101184-unit globe to 78.5 px at the eye plane. Entries are width × height in eye diameters. The felt edge adds about 1–2 px of uncertainty.

| Sound | Art | Model | Difference |
|---|---:|---:|---:|
| O | 0.756 × 0.793 | 0.764 × 0.803 | +0.008 × +0.010 |
| OO | 0.451 × 0.451 | 0.484 × 0.471 | +0.033 × +0.020 |

O measures 60 × 63 px, OO 38 × 37 px and startled 60 × 62 px in the front render. The OO opening is a little wide. The tongue is visible along the bottom of O and startled. OO shows dark red lining across the opening.

## Turnaround plates

Each triple gives **height / width / position** in units of L, from neck to tail. Height is the vertical difference from the tip to the green edge at the middle of the root. Width is the broadest visible horizontal span including the wrapped rim. Position is the root midpoint’s x minus nose x21. The model isolates each plate above the back. Overlap in the drawing hides some width, especially on plates 4 and 6. Root estimates can shift by roughly 5–10 px. These measurements include the forward fan from `ce82a97`. The head pass left the plates unchanged.

| measure | pixels | share | how measured | model | difference |
|---|---:|---:|---|---:|---:|
| Plate 1 | 51 / 54 / 191 | 0.068 / 0.072 / 0.253 | Tip y485, root (212,536), width x183–237 at y521 | 0.061 / 0.073 / 0.235 | -0.007 / +0.001 / -0.018 |
| Plate 2 | 78 / 68 / 240 | 0.103 / 0.090 / 0.318 | Tip y432, root (261,510), width x224–292 at y480 | 0.086 / 0.102 / 0.310 | -0.017 / +0.012 / -0.008 |
| Plate 3 | 86 / 89 / 296 | 0.114 / 0.118 / 0.392 | Tip y367, root (317,453), width x277–366 at y411 | 0.102 / 0.125 / 0.395 | -0.012 / +0.007 / +0.003 |
| Plate 4 | 96 / 66 / 359 | 0.127 / 0.087 / 0.475 | Tip y307, root (380,403), width x339–405 at y375 | 0.106 / 0.131 / 0.487 | -0.021 / +0.044 / +0.012 |
| Plate 5 | 128 / 131 / 437 | 0.170 / 0.174 / 0.579 | Tip y267, root (458,395), width x400–531 at y350 | 0.163 / 0.183 / 0.568 | -0.007 / +0.009 / -0.011 |
| Plate 6 | 90 / 87 / 514 | 0.119 / 0.115 / 0.681 | Tip y346, root (535,436), width x507–594 at y414 | 0.126 / 0.135 / 0.679 | +0.007 / +0.020 / -0.002 |
| Plate 7 | 92 / 92 / 568 | 0.122 / 0.122 / 0.752 | Tip y416, root (589,508), width x552–644 at y461 | 0.134 / 0.127 / 0.763 | +0.012 / +0.005 / +0.011 |
| Plate 8 | 53 / 58 / 615 | 0.070 / 0.077 / 0.815 | Tip y487, root (636,540), width x611–669 at y526 | 0.072 / 0.087 / 0.821 | +0.002 / +0.010 / +0.006 |

## Outfit plates · sculpting target

Read **height / width**, both divided by the tallest plate’s height in that view. The right drawing gives 172 px for plate 2. The left drawing reveals more of plate 1, so its reference is the same neighbour at 161 px (y172–333). The model reference is its own tallest plate, currently plate 5. For scale, the outfit peak measures 3.44 near-eye diameters (172 / 50) and the model peak measures 2.44 (0.1631 L / 0.0668 L). The comparison pairs visible tips by order only. The two drawings do not establish which of the eight existing plate bones should carry each shape.

The first plate peeks out behind the crown. The largest rises beside the neck, followed by three progressively smaller bow-bearing plates and a small terminal plate above the big bow. The raised neck, overlapping rims and foreshortening make the middle heights close. The last root is hidden, with about 15–20 px of uncertainty.

| measure | pixels | share | how measured | model | difference |
|---|---:|---:|---|---:|---:|
| Plate 1 | 150 / 70 | 0.932 / 0.435 | Left y196–346 at root x462, width x420–490 at y246 | 0.376 / 0.446 | -0.556 / +0.011 |
| Plate 2 | 172 / 114 | 1.000 / 0.663 | Right y166–338 at root x1398, width x1362–1476 at y259 | 0.525 / 0.625 | -0.475 / -0.038 |
| Plate 3 | 159 / 104 | 0.924 / 0.605 | Right y236–395 at root x1476, width x1448–1552 at y336 | 0.624 / 0.764 | -0.300 / +0.159 |
| Plate 4 | 158 / 99 | 0.919 / 0.576 | Right y318–476 at root x1546, width x1528–1627 at y412 | 0.648 / 0.805 | -0.271 / +0.229 |
| Plate 5 | 149 / 95 | 0.866 / 0.552 | Right y405–554 at root x1638, width x1608–1703 at y495 | 1.000 / 1.120 | +0.134 / +0.568 |
| Plate 6 | 114 / 73 | 0.663 / 0.424 | Right y468–582 at root x1715, width x1684–1757 at y541 | 0.769 / 0.826 | +0.106 / +0.402 |
| Plate 7 | — | — | No separate tip resolved in outfit | 0.819 / 0.776 | — |
| Plate 8 | — | — | No separate tip resolved in outfit | 0.443 / 0.531 | — |

## Gown and accessories

These shares use **one near eye diameter** in the same drawing. The right drawing’s near eye spans x1263–1313 at y288 (50 px) in the side pose. The left drawing’s near eye spans x384–438 at y351 (54 px). The model diameter is 0.101184 game units. Eye scale works with the raised head and covered feet, but the closer head can make distant cloth look smaller. Both poses are oblique. Compare widths as projected spans, especially the front opening and the turned bow.

| measure | pixels | share | how measured | model | difference |
|---|---:|---:|---|---:|---:|
| Gown width, side | 987 | 19.740 | Right outer net x1033–2020, widest extent across all folds | 17.202 | -2.538 |
| Gown height, side | 533 | 10.660 | Right top of sash y459 to lowest distinct net y992, excluding shadow | 8.177 | -2.483 |
| Gown width, front | 959 | 17.759 | Left outer net x57–1016. Raised foreleg and three-quarter view | 19.285 | +1.526 |
| Large bow width | 177 | 3.540 | Right loop span x1643–1820, excluding tails | 3.860 | +0.320 |
| Large bow height | 83 | 1.660 | Right loop envelope y535–618 | 1.460 | -0.200 |
| Bow including tails | 259 | 5.180 | Right highest loop to lowest point y535–794 | 3.846 | -1.334 |
| Left tail drop | 205 | 4.100 | Knot centre y589 to pointed end near (1742,794) | 2.962 | -1.138 |
| Right tail drop | 180 | 3.600 | Knot centre y589 to pointed end near (1874,769) | 2.646 | -0.954 |
| Shoulder flower diameter | 75 | 1.389 | Left peach petals across (531,529) to (588,578), excluding ribbon | 1.691 | +0.302 |
| Crown width | 115 | 2.130 | Left along tilted band from (338,282) to (445,325) | 1.938 | -0.192 |
| Crown height | 69 | 1.278 | Left centre bead (405,232) to band (378,295), normal to its tilt | 1.947 | +0.669 |

The crown band sits behind the brows and descends towards each temple. The model height includes the tilt and the lowered sides. The bow and gown measurements carry over from the previous fit. In the bind pose the nearest sampled point on each plate knot falls within 0.10 drawing px of the body mesh. The two large knots come within 0.12 px of the bell skirt. Tail drops give the vertical hang. Following the folds would give a longer fabric length. The model flower uses its widest petal pair in 3D. The artwork projects the tilted flower and curved crown onto the page.

## Visible tiers, top to bottom

The right drawing gives a **520 px local drop** near x1485, about 46% across the skirt. The overall extremities above occur at different x positions. Here each share uses the same local sash-to-net height. I followed the lower edge of each successive layer, including the pink lips on the gold tiers. This measures exposed cloth only. Scallops and transparent folds move a boundary by about 10–20 px. The model samples the near flank within two percentage points of that station.

| measure | pixels | share | how measured | model | difference |
|---|---:|---:|---|---:|---:|
| Pink sash | 47 | 0.090 | Right y460–507 | 0.114 | +0.024 |
| Pink flounce | 81 | 0.156 | Right y507–588 | 0.029 | -0.127 |
| Upper gold | 90 | 0.173 | Right y588–678 | 0.182 | +0.009 |
| Upper pink net | 100 | 0.192 | Right y678–778 | 0.228 | +0.036 |
| Lower gold | 122 | 0.235 | Right y778–900 | 0.226 | -0.009 |
| Lower pink net | 80 | 0.154 | Right y900–980 | 0.222 | +0.068 |

## Repeat after a sculpt

Run `.venv-art/bin/python tools/estela_proportions.py` from the clone root. It writes the three bare orthographic views to `.jobs/astra/` and prints the measurements. The chart above uses the exported bind pose with the game’s eye positions and radii. The pupils and lighting are simplified for inspection. Each view uses 750 px per game unit. The separate measurement pass uses 1500 samples along L, currently 1.515484 game units.

The outfit readings use the default `bell`, `bow0` and `crown0` meshes at rest, before motion or shader effects. Recheck the component order if the sewing pattern changes. Keep the art columns fixed and refresh the last two columns and the neutral views together.
