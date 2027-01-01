"""Check for exposed lining or tongue in the exported closed poses.

Run .venv-art/bin/python tools/estela_smile.py after building Estela.
Sample the entire sphere from the inside, so a leak under the chin counts
even when a front portrait looks fine. Also check that rays can get out
when the lips part. These checks use only poses with zero jaw rotation.
"""
import numpy as np
from PIL import Image
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh
from estela_proportions import surfaces


def escaped(points, faces, red):
    scene = EmbreeScene()
    mesh = TriangleMesh(scene, np.ascontiguousarray(points[faces], dtype="f"))
    rng = np.random.default_rng(758)
    samples = np.repeat(points[red], 24, axis=0)
    count = 0
    for _ in range(12):
        direction = rng.normal(size=samples.shape).astype("f")
        direction /= np.linalg.norm(direction, axis=1, keepdims=True)
        # Start just past the surface itself, in the direction of the ray.
        hits = scene.run(samples + direction * .00001, direction)
        count += np.count_nonzero(hits < 0)
    return count, 12 * len(samples)


def check():
    face, faces = next((a, f) for name, a, f in surfaces() if name == "cloth" and "shapes" in a)
    v = face["POSITION"]
    shapes = face["shapes"]
    atlas = np.asarray(Image.open("models/estela/estela_color.png"))
    x, y = np.floor(face["TEXCOORD_0"] * len(atlas)).astype(int).T
    r, g, b = atlas[y, x, :3].T
    # Confine the colour test to the muzzle so it excludes the dark eyelash yarn.
    red = (v[:, 1] < .74) & (v[:, 2] < -.55) & (r > g * 1.45) & (r > b * 1.32)
    assert red.any(), "No lining samples. Check the muzzle bounds and dyes."
    for mood, smile, cheek in [("bind", 0, 0), ("rest", .5, .15), ("happy", .85, .55),
                               ("MM", .5, .15), ("lip lift", .5, .15)]:
        points = v.copy()
        for side in ("_l", "_r"):
            points += smile * shapes["smile" + side] + cheek * shapes["cheek" + side]
        if mood == "MM":
            points += shapes["press"]
        if mood == "lip lift":
            points += shapes["lip_up"] + shapes["lip_down"]
        misses, rays = escaped(points, faces, red)
        print(f"{mood}   {misses} of {rays} rays escaped")
        assert (misses > 0) == (mood == "lip lift"), mood


if __name__ == "__main__":
    check()
