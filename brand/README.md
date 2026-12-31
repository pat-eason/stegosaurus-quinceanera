# Logo, icons and store art

Every icon and store tile is built from eight paintings in `masters/`.

    python3 -m pip install pillow
    python3 brand/build.py --check

This writes `export/` in about four seconds, then copies the icons and logo the game uses into `platform/` and `assets/brand/`. To change the art, replace a painting and run it again. `export/` is not kept in git, because the script rebuilds it.

| Folder in `export/` | What it holds | Where the sizes come from |
|---|---|---|
| `mac`, `windows`, `ios` | Desktop and phone icons, copied to `platform/`, which `export_presets.cfg` uses | Apple and Microsoft guidelines |
| `apple/AppIcon.icon` | Layered icon for Icon Composer, used by the Mac preset. It needs Xcode to compile | Apple guidelines |
| `xbox` | Store art, plus the console's own logos and splash screen | Microsoft's store listing and shell visuals pages |
| `steam` | Store capsules, library art and icons | Steamworks |
| `playstation`, `switch` | Best guess tiles and backgrounds | **Not confirmed.** Sony and Nintendo publish these only in their partner portals. Check them there before submitting |

The logo is separate from the scenes, so it can move for each shape. Its place on each tile is in the `TILES` table at the top of `build.py`. Xbox needs the title in the upper two thirds, and `--check` tests for that.

This folder has a `.gdignore`, so Godot does not import the paintings or ship them with the game.
