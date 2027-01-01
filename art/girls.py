"""The other birthday girls: round 1 bodies in the family's wool, with the sculpted face that FaceRig moves."""
from dinosaur import *


class Girl(Dinosaur):
    def __init__(self, name, skin, strand, belly, grow=1.0, thick=1.0): super().__init__(name, skin, strand, belly, grow=grow, thick=thick)
