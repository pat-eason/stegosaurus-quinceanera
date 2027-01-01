"""The same kit on all fours: a small ceratopsian. python tools/make_character.py sample_four shapes"""
from dinosaur import *

w = Dinosaur("sample_four", "8a6bb0", "c9b2e0", "efe3c8", floor=800, middle=560, scale=0.0012)
ROSE, BROW_ = w.looped("d9708a", "f4b0bc", 0.4), w.felted("3c2a58", 0.4); WOOD = w.cloth(wood("d9a05c"))
w.body_of([(330, 330, 84), (372, 380, 100), (440, 440, 130), (540, 470, 148), (650, 470, 138), (750, 480, 96), (840, 510, 54), (910, 540, 18)],
          hips=(680, 480), chest=(460, 450), neck=[(385, 395)], head=(335, 345), tail=[(770, 490), (850, 515)])
w.legs([(440, 560, 92, 66), (438, 650, 98, 60), (436, 730, 100, 54)], foot=(422, 74, 62), front=True, button=WOOD)
w.legs([(680, 560, 92, 76), (690, 650, 100, 64), (692, 730, 102, 56)], foot=(678, 78, 64), button=WOOD)
w.head_at(268, 262, 0.0021, "round", brow_cloth=BROW_, lids=ROSE)
for s in (-1, 1): w.cord("head", w.rows((326, 150, 44 * s, 27), (300, 100, 60 * s, 20), (292, 50, 70 * s, 7)), w.HORN, 700, lumps=0.0008)
fc = w.at_px(408, 255)  # A scalloped frill, as a thin cup behind her head.
def frill(P): d = P - fc; r, a = np.hypot(d[:, 0], d[:, 1]), np.arctan2(d[:, 0], d[:, 1]); return smax(np.abs(d[:, 2] - 0.9 * r * r) * 0.9 - 0.012, (r - 0.215 - 0.022 * np.abs(np.cos(3.5 * a))) * 0.9, 0.010)
w.part(frill, fc - A(0.27, 0.27, 0.05), fc + A(0.27, 0.27, 0.12), 3000, [(w.id("head"), fc, fc + A(0, 0.01, 0))], ROSE, voxel=0.0048)
w.soft("tail1", "tail2", limp=0.12, way="back")
w.looks("rest", "happy", "embarrassed", "delighted", "sad", "startled", "cross", "laughing")
if __name__ == "__main__": w.finish()
