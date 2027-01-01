# The look of the three apps: modern tech, cut from felt

Pat (2026-12-31): the apps "should be modern tech with a felt, jurassic spin", not the game's own logo style. Pat approved this direction the same day: "branding for the apps looks good".

`python3 look/export.py` draws everything into `export/` from `marks.py`, `glyphs.py`, `fonts/` and `../colors.json`. `board.py` and `shot.js` made the review board; their paths expect a scratch folder.

## The idea
A real phone app, designed by dinosaurs. Felt is only the material: the mark, the main button and the icons are cut from one flat color of felt. Never use stitches, googly eyes, puffy letters, patchwork or the game's fonts and pink inside an app.

## Type (all SIL Open Font License, in `fonts/`)
| App | Name | Text |
| --- | --- | --- |
| Extinctagram | Outfit 600 | Outfit 400, 600 |
| Facebones | Bricolage Grotesque 800 | Onest 400, 600 |
| TriceraTok | Unbounded 800 | Figtree 400, 600 |

Sizes on a phone 390 wide: names and counts 20, body 15, small print 13. The app's name in a header is 28 tall. These fonts cover Latin letters with accents, ñ and ¿ ¡.

## Layout, on a phone 390 by 844
- 18 at the sides, spacing in steps of 4. Press targets at least 44 wide and tall; icons 28 inside them.
- **Header:** name on the left, two icons on the right. **Bottom bar:** five icons, 78 tall.
- **Extinctagram:** white page. Egg-shaped profile picture (90 by 102, corners `50% / 58% 58% 42% 42%`) with a 3 wide orange ring. Counts beside it. One orange button, corners 12. Square photos two across with 3 between them, edge to edge.
- **Facebones:** pale blue page, white cards with corners 18 and 10 between them. Photos fill the card's width. Three word buttons under each post.
- **TriceraTok:** the video fills the screen. Buttons run down the right side, words sit bottom left over a dark fade. The add button is a lime rounded block.

## Color
In `../colors.json`. Words on orange are ink, never white (white is only 3.2 to 1). Every pair of page and text listed there is at least 4.5 to 1.

## Icons
Outline means not pressed, solid means pressed: stomp and stomped, bone and bone-thrown, horn and horned. The pressed ones carry the app's color. `icons-white` is for tinting in the game or for dark screens; `svg` is for web pages.

## Staying clear of the real apps
No camera outline or purple-to-orange blend, no white "f" on blue, no music note, no cyan and red edges. A lawyer still needs to check the names before release.
