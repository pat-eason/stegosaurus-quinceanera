"""A whole character to copy: a duckbill on two legs. Numbers are pixels of an imagined side view, 1000 tall, looking left.
python tools/make_character.py sample shapes"""
from dinosaur import *

w = Dinosaur("sample", "c98a3e", "f0c486", "efe0bd", floor=1000, middle=500, scale=0.0012)
TEAL, PLUM, BROW_ = w.looped("2f7f7b", "7cc0b6", 0.4), w.felted("7a3558", 0.4), w.felted("4a2c1c", 0.4); WOOD = w.cloth(wood("d9a05c")); DOTS = w.cloth(spotted("7a3558", "f4e0b8", 0.022))

# Her body: one tube, from the top of her neck to the tip of her tail, and the joints along it.
w.body_of([(436, 262, 62), (442, 340, 70), (458, 430, 88), (486, 530, 122), (520, 630, 146), (570, 710, 134), (660, 750, 96), (750, 770, 62), (830, 776, 36), (890, 770, 15)],
          hips=(545, 690), chest=(492, 560), neck=[(452, 420)], head=(436, 300), tail=[(660, 750), (750, 770), (830, 776)])
w.legs([(540, 740, 92, 84), (530, 830, 98, 72), (530, 920, 100, 58)], foot=(505, 92, 72), button=WOOD)
w.arms([(470, 500, 104, 36), (440, 590, 138, 34), (400, 650, 132, 30), (372, 676, 118, 29)], button=WOOD)

# Her head, from one that already works, then her own crest and bow tie.
w.head_at(372, 196, 0.0019, "round", brow_cloth=BROW_, lids=TEAL)
w.bone("crest", "head", w.at_px(450, 130)); w.cord("crest", w.rows((400, 120, 0, 34), (470, 88, 0, 36), (550, 76, 0, 32), (620, 92, 0, 20)), TEAL, 1500, lumps=0.0012)
w.bone("bow", "chest", w.at_px(392, 420)); w.bow("bow", lay(w.shape, w.at_px(456, 424)[None], A((0, 0, -1)), far=0.4)[0] + A(0, 0, 0.012), (0, 0.1, -1), 0.085, DOTS)

# What moves, and how she feels.
w.soft("tail2", "tail3", limp=0.12, way="back")
w.joins("crest", "raise", turn=(0.35, 0, 0)); w.joins("crest", "frown", turn=(-0.22, 0, 0)); w.joins("bow", "smile", turn=(0, 0, 0.10), talk=0.06)
w.moods(smug={"smile": 0.6, "smile_r": 0.3, "lid": 0.34, "up_r": 0.5, "look": (0.4, 0.0)})
w.looks("rest", "happy", "smug", "delighted", "sad", "startled", "cross", "laughing")
if __name__ == "__main__": w.finish()
