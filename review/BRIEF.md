# Art review brief

A cozy, silly puzzle game in Godot 4.8 (Forward+ on computers, Mobile on phones, must run at 60 fps on an iPhone). Felt puppet dinosaurs plan a quinceañera inside a toy room on a craft table, seen from above through a tilt-shift lens.

Pat, whose game it is, said: "the diorama style is adorable and the bouncy, floppy animations are perfect. the other assets could be improved so that they look as good as the primary actor."

- **Primary actor, the quality bar:** `before/estela.jpg`. Do not redesign her.
- **To improve:** Abuela (a dinosaur grandmother), the three little cousins, Tío Ankylosaurus, the cake, the room and the craft table props.
- **Agreed art direction:** limp button rag dolls, made of patchwork scraps with button joints, visible stitches, droopy necks and noodle limbs. See `reference/`.
- **Constraints:** every model is built in GDScript from meshes, a skinned tube with spring bones, and procedural shaders. No imported models or image textures. Each guest has to read at about 90 pixels tall, and fit one tile, which is 1 unit wide.

The code is in `scripts/guest.gd`, `scripts/estela.gd`, `scripts/play_set.gd`, `scripts/felt.gd` and `shaders/`.
