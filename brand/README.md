# Logo, icons and store art

Every icon and store tile is built from eight paintings in `masters/`.

    python3 -m pip install pillow
    python3 brand/build.py --check

This writes `export/` and the project's `icon.png` in about four seconds. To change the art, replace a painting and run it again. Only the icons the game needs are kept in git; the store tiles are ignored because the script rebuilds them.

| Folder in `export/` | What it holds | Where the sizes come from |
|---|---|---|
| `mac`, `windows`, `ios` | Desktop and phone icons, already set in `export_presets.cfg` | Apple and Microsoft guidelines |
| `apple/AppIcon.icon` | Layered icon for Icon Composer. Not used by the presets yet, because it needs Xcode to compile | Apple guidelines |
| `xbox` | Store art, plus the console's own logos and splash screen | Microsoft's store listing and shell visuals pages |
| `steam` | Store capsules, library art and icons | Steamworks |
| `playstation`, `switch` | Best guess tiles and backgrounds | **Not confirmed.** Sony and Nintendo publish these only in their partner portals. Check them there before submitting |

The logo is separate from the scenes, so it can move for each shape. Its place on each tile is in the `TILES` table at the top of `build.py`. Xbox needs the title in the upper two thirds, and `--check` tests for that.

This folder has a `.gdignore`, so Godot does not import the paintings or ship them with the game.
