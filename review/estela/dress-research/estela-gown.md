# Estela's gown: fabric, folds and sewing

Marks: **[S]** from a source, **[T]** tested in Blender 5.2.6 for this, **[A]** measured by eye off estela-outfit.png (right-hand view), **[E]** Claude's estimate.
"W" is the gown's full width in that view (958 px of a 2000 px wide picture).

## 1. What the art shows
- **The pink ruffles are square-weave net, not bridal tulle.** The holes are a visible square grid, like stiff gauze or crinoline net. Bridal tulle has fine hexagon or diamond holes [S1], which would read as fog here. About 175 holes across W (0.57% of W each) [A].
- **The folds are rounded tubes.** Each has a broad, softly rounded front, turns back under itself and shows a curl at the hem. They are not zigzag pleats.
- **The gold tiers are flatter and sheer**, with wispy fibres laid through them. Pink shows through at the thin spots.
- **Gown width to height is 1.86 : 1** [A]. It is one dome around back and hips, open at the chest and front legs.

Tiers from the top, as a share of waist-to-floor height at the middle of the view [A]:

| Layer | Visible depth | Edge |
|---|---|---|
| Pink waistband, felt flowers on it | 8% | plain |
| Sheer pink and gold flounce | 14% | scalloped, sequins |
| Gold tier 1 | 18% | scalloped, sequins, pink felt lip |
| Pink net 1 | 19% | thin rolled hem |
| Gold tier 2 | 25% | scalloped, sequins, pink felt lip |
| Pink net 2 | 15% | thin rolled hem, just off the floor |

Make each layer longer than what shows: tuck another 30 to 40% of its depth up under the layer above [E], so no gap opens when she twirls.

## 2. Volume: what holds it up
Real gowns hold their shape with a structure underneath, not with stiff outer cloth: a hoop, usually with 4 to 6 rings on a ball gown and the widest at the hem [S2], then a tulle petticoat to hide the ridges [S3], and 8 to 15 tulle layers for ball gown volume [S4]. A ballet tutu gets its flat plate from a wire hoop in a stitched channel, with the stiffest nets in the middle and soft nets outside [S5].

**So: build a hidden dome (the hoop) as a collision body and lay every tier on it.** Don't raise bending stiffness to get volume. In Blender it does little at normal weights and collapses light cloth when pushed to 50 to 500 [T].

Fullness is flat cloth length divided by the seam it is gathered to:

| Piece | Fullness | Basis |
|---|---|---|
| Pink net tiers | 3 : 1 | a tulle skirt gathered 3 : 1 [S6]; sheer ruffles 1.5 to 2.5 [S7]; 3 matches the art's deep tubes [T, E] |
| Gold tiers | 1.6 to 2 : 1 | [E], from the shallower folds |
| Top flounce | 1.5 : 1 | [E] |
| Hidden petticoat | each tier about 2x the one above | [S8] |

Use 2 net layers per pink tier with their folds offset [E]. About 36 to 44 folds round the full hem of the bottom net [E, from the visible half], with widths varied by 25%.

## 3. Cloth simulation settings
Picture: ruffle-swatches.png. Code: ruffle_swatch.py.

**Start shape matters more than any slider** [T]:
1. Zigzag or sine pleats stay knife-edged. Start from the "ribbon candy" curve instead: tangent angle = psi x sin(2 pi s) along the cloth. Fullness fixes psi: 1.5 gives 69 deg, 2 gives 87, 2.5 gives 97, 3 gives 104. Above 90 the fold tucks under itself, which is the look in the art.
2. The fold count you start with is mostly the count you get, so set it from the art.
3. Make folds shallow at the seam (about 35% depth) and full depth at the hem.

Tested values. Seam ring radius 1 unit, tier depth 0.5 unit, vertices about 0.015 apart across and 0.04 down, 20 per fold:

| Cloth | Vertex mass | Tension / compression | Shear | Bending |
|---|---|---|---|---|
| Pink net | 0.03 to 0.05 | 15 / 15 | 5 | 5 |
| Sheer gold | 0.1 | 15 / 15 | 5 | 5 |
| Satin | 0.15 | 15 / 15 | 5 | 0.5 |

Quality 6, air 1, self collision on, 0.004 collision gap, 50 frames; 6 to 8 seconds a swatch on 4 cores.

- **Weight flattens folds.** With mass 0.3 instead of 0.05, fold depth fell from 0.13 to 0.08. Fullness 1.5, 2.5 and 3.5 gave 0.05, 0.13 and 0.18 [T].
- **Blender's silk preset (mass 0.15, bending 0.05) is too limp for net.** At mass 0.05, dropping bending from 5 to 0.05 cut fold depth from 0.12 to 0.08 [T].
- **Mass is per vertex**, so it changes with scale. A gown 10x smaller with the same mass sagged; mass / 100 brought the shape back [T]. Rule: multiply mass by (scale)^2. If you subdivide, divide mass by the same factor as the vertex count rises [E].
- **Real stiffness order:** organza 0.28, polyester satin 0.21, tulle 0.04, chiffon 0.04 (Taber units) [S9]. Soft tulle is 7x limper than organza, so her net must be the stiff kind.
- Real weights: tulle 15 to 60 g/m2, organza 20 to 70, charmeuse 70 to 130, duchess satin 250 to 400 [S4].

## 4. Materials in Godot
The project's plan is the Mobile renderer. It has no subsurface scattering [S10], so use **Backlight** for glow through cloth. Plain Alpha casts no shadows and can sort wrongly; Alpha Scissor and Alpha Hash both cast shadows [S11].

| Cloth | Roughness | Other settings (all [E]) |
|---|---|---|
| Pink net | 0.75 | Alpha Scissor with alpha-to-coverage (needs MSAA), cull off, backlight about 40% of the color. Thread covers about 50%, so two layers hide 75% and three hide 87%: overlaps go denser by themselves. When a hole nears one pixel, swap to a hole-free texture with Alpha Hash at the same 50%. |
| Sheer gold | 0.45 | Alpha Hash at 70 to 80%, backlight warm gold, fibre normal map, gold flecks in the metallic map |
| Satin bow and slippers | 0.35 | metallic 0, specular 0.55, anisotropy 0.6 along the ribbon (mesh needs tangents), opaque |
| Sequins and gold beads | 0.15 to 0.2 | metallic 1, real geometry on the edge rows |
| Felt flowers, scallop lip | 0.95 | opaque, fuzz normal, slight rim |

- Satin is glossy because long threads float on one side. Measured charmeuse has a very tight highlight along the thread (width 2.5 deg) and three separate highlights across a fold; its cross threads are broad and dull (30 deg) [S12]. That is why satin shows long bright streaks on folds, and why a round highlight reads as plastic.
- Some guides give satin a metalness of 0.4 to 0.6 [S13]. Real satin is not metal (refractive index 1.54 [S12]); keep 0 and use anisotropy.
- Tint the pink net's deep folds darker and warmer in vertex color. That hides the lack of real light bounce between layers [E].

## 5. The sewing people will notice
- **Gathered seam:** folds start in tiny, tight puckers under the waistband, then merge into the big folds. Add a small pucker normal map in the top 10% of each tier [E].
- **Scallops:** each about 10 to 15% of W, uneven, meeting in sharp upward points [A]. A bumpy pink felt cord runs under the edge, about 1% of W thick.
- **Sequin edge:** one row just above the cord, each about 1.3% of W across, touching or slightly overlapping and tilted at different angles [A]. Couture ways to sew them: a back stitch per sequin so they all face one way, or a bead on top with the thread going back through the same hole [S14]. Show the center hole and a short thread or bead. Vary the tilt by 15 to 25 deg so they flash one at a time when she moves [E].
- **Loose sequins and beads** thin out toward the waist [A].
- **Flowers:** 6 to 7 padded petals, about 5.5% of W, gold bead center, set in the gold tiers near the scallops [A]. Attach at the center only, so petals lift off the cloth [E].
- **Net hem:** a doubled, denser line one or two holes wide [A]. Real gowns use horsehair braid to keep a hem full and bell-shaped [S15]; copy that by pinning the hem's fold shape loosely or giving the last two rows more bending [E].
- **Big bow:** 18% of W wide, tails 21% of W long and 5% wide, cut on a slant, with stitching along both edges [A]. Loops are padded and open at the ends, the knot is small and pinched with 3 to 4 creases. Loops need interfacing in real life [S16], so treat them as nearly rigid and let only the tails swing.
- **Shoulder ribbon:** twisted band over the shoulder, one large peach flower at the join, one satin tail down the front leg [A].

## 6. Movement
- Small things swing fast. A hanging length L swings in 2 pi sqrt(L/g): 5 cm takes 0.45 s, a person's 1 m skirt takes 2 s. Pick which size she should feel like and scale gravity to suit. Around 0.7 to 0.9 s should read as a toy with a grand gown [E].
- In a twirl, loose cloth lifts to about atan(w^2 r / g) from hanging, where w is turn speed in radians per second [physics, ignoring air]. Net trails and settles last, satin tails lead and overshoot.
- Move the hidden dome first, then let each tier follow a beat later, outer hems last [E].

## Sources
- S1 [Blair Nadeau, The truth about tulle](https://www.blairnadeau.com/blogs/one-stitch-at-a-time/the-truth-about-tulle)
- S2 [Jovani, What goes under a quinceañera dress](https://www.jovani.com/blog/quinceanera-guid/what-goes-under-a-quinceanera-dress/)
- S3 [Jovani, Why quinceañera dresses are so big](https://www.jovani.com/blog/quinceanera-guid/why-are-quinceanera-dresses-so-big/)
- S4 [BYG Wedding Factory, wedding fabrics compared](https://bygweddingfactory.com/blogs/news/wedding-dress-fabrics-compared-mikado-vs-satin-vs-crepe-vs-organza-vs-tulle) (a seller's typical ranges)
- S5 [Toronto Metropolitan University, study of a Symphony in C tutu](https://www.torontomu.ca/content/dam/fashionresearchcollection/research-articles/A_Study_of_a_Ballet_Costume_from_Symphony_in_C.pdf)
- S6 [Toronto Metropolitan University, A Romantic Tutu](https://www.torontomu.ca/content/dam/fashionresearchcollection/research-articles/Making_History_-_A_Romantic_Tutu.pdf)
- S7 [Historical Sewing, yardage for ruffles](https://historicalsewing.com/?p=4490)
- S8 [This Blog Is Not For You, petticoat tutorial](https://thisblogisnotforyou.com/petticoat_tutorial/)
- S9 [Krdu 2014, testing of wedding dress fabric, Eastern Michigan University](https://commons.emich.edu/cgi/viewcontent.cgi?httpsredir=1&article=2218&context=theses)
- S10 [Godot Lab, StandardMaterial3D](https://godotlab.org/en/tutorials/standard-material-3d) (third party; Godot's own page could not be read here, so confirm in 4.8)
- S11 [BaseMaterial3D reference, 4.5 mirror](https://rokojori.com/en/labs/godot/docs/4.5/godot/basematerial3d-class)
- S12 [Sadeghi and others 2013, microcylinder cloth model](https://datarepo.eng.ucsd.edu/visiondata/obisker/public_html/cloth/microcylinder-sg13.pdf) (row names in its table matched by inference)
- S13 [Roblox material reference](https://create.roblox.com/docs/en-us/art/modeling/material-reference.md)
- S14 [SewGuide, how to sew sequins](https://sewguide.com/how-to-sew-sequins/)
- S15 [SewGuide, horsehair braid](https://sewguide.com/horsehair-braid/)
- S16 [SewGuide, make a big bow](https://sewguide.com/make-a-big-bow/)
