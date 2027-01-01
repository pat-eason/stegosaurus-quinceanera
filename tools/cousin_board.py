"""Puts the three cousins under their drawings. python tools/cousin_board.py <folder of kin_sheet pictures> <out.jpg>"""
import sys
from PIL import Image
folder, out = sys.argv[1:]; art = "/mnt/project-files/concept-art/"; W = 1920
a = Image.open(art + "guests/cousins-sheet.png").convert("RGB"); a = a.resize((W, a.height * W // a.width), 3).crop((0, 0, W, 500)); e = Image.open(art + "expressions/cousins-expressions.png").convert("RGB"); e = e.resize((W, e.height * W // e.width), 3)
c = W // 9; f = W // 5; h = e.height // 3; o = Image.new("RGB", (W, 500 + 330 + 3 * (h + f)), (240, 231, 219)); o.paste(a, (0, 0))
m = [Image.open(f"{folder}/cousin{i}.png").convert("RGB") for i in range(3)]; s = m[0].width // 4; cell = lambda i, k: m[i].crop((k % 4 * s, k // 4 * s, k % 4 * s + s, k // 4 * s + s))
for i in range(3):
    for k, v in enumerate((0, 1, 2)): o.paste(cell(i, v).resize((330, 330), 3).crop((58, 0, 58 + c, 330)), (i * 3 * c + k * c, 500))
    y = 830 + i * (h + f); o.paste(e.crop((0, i * h, W, i * h + h)), (0, y))
    for k in range(5): o.paste(cell(i, 4 + k).resize((f, f), 3), (k * f, y + h))
o.save(out, quality=88)
