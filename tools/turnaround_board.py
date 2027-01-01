"""Her four sides under her turnaround. python tools/turnaround_board.py <folder of turn-*.png> <picture>"""
import sys
from PIL import Image
art = Image.open("review/estela/art/estela-turnaround.png").convert("RGB")
out = Image.new("RGB", (2048, 1340), (239, 230, 220)); out.paste(art.crop((0, 230, 2048, 900)), (0, 0))
for name, left, wide in (("side", 0, 800), ("front", 800, 330), ("back", 1150, 326), ("three-quarter", 1480, 568)):
    im = Image.open(f"{sys.argv[1]}/turn-{name}.png").convert("RGB"); mid = {"side": 400, "front": 237 + 0, "back": 238}.get(name, 400)
    a = 0 if name == "side" else 400 - {"front": 163, "back": 162, "three-quarter": 262}[name]; out.paste(im.crop((a, 0, a + wide, 670)), (left, 670))
out.save(sys.argv[2])
