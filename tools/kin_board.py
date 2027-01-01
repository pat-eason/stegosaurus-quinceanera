"""python tools/kin_board.py <name> <folder> <out.jpg>: a relative under the drawn sheet and expressions."""
import sys
from PIL import Image
name, folder, out = sys.argv[1:]; art = "/mnt/project-files/concept-art/"; sheet = {"primo": "chuy"}.get(name, name)
m = Image.open(f"{folder}/{name}.png").convert("RGB"); a = Image.open(f"{art}guests/{sheet}-sheet.png").convert("RGB"); e = Image.open(f"{art}expressions/{sheet}-expressions.png").convert("RGB")
W = 1920; h = W * 9 // 16; c = W // 4; o = Image.new("RGB", (W, h * 87 // 100 + c + h + 2 * c), "white"); y = 0
a = a.resize((W, h), 3).crop((0, h * 3 // 100, W, h * 90 // 100)); o.paste(a, (0, 0)); y = a.height; m = m.resize((W, c * 3), 3); o.paste(m.crop((0, 0, W, c)), (0, y)); y += c
e = e.resize((W, h), 3)
for r in (0, 1): o.paste(e.crop((0, r * h // 2, W, r * h // 2 + h // 2)).resize((W, c)) if 0 else e.crop((0, r * h // 2, W, r * h // 2 + h // 2)), (0, y)); o.paste(m.crop((0, c * (r + 1), W, c * (r + 2))), (0, y + h // 2)); y += h // 2 + c
o.crop((0, 0, W, min(y, o.height))).save(out, quality=88)
