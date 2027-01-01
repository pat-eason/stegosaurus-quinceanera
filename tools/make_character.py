"""Builds a character from art/<name>.py, checks it and lays it beside its drawings.

python tools/make_character.py <name> [shapes|face|draft|final|look] [--sheet drawing.png] [--faces drawing.png] [--out folder] [--turn 30] [--threads 2]

shapes  Bare shapes from four sides, in about half a minute. Get the body and head right here first.
face    Every sound and the steps between them, and the checks for what goes wrong in mouths. Under a minute.
draft   Everything at 1024 pixels, imported into the game, checked and beside its drawings. A few minutes.
final   The same at full size.
look    Only the pictures and the checks again, for changes to its scripts.

Uses the Python it is run with (see README.md for what that needs) and Godot, from GODOT, the path, or Applications."""
import argparse, fcntl, glob, os, re, shutil, subprocess, sys, tempfile, time
from PIL import Image
HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ART = os.environ.get("CONCEPT_ART", "/mnt/project-files/concept-art")
p = argparse.ArgumentParser(); p.add_argument("name"); p.add_argument("stage", nargs="?", default="draft", choices="shapes face draft final look".split())
for o in ("--sheet", "--faces", "--out"): p.add_argument(o)
p.add_argument("--threads", default="2"); p.add_argument("--turn", default="30", help="how far the faces on her sheet are turned away, 0 for straight on"); a = p.parse_args(); name = a.name; out = a.out or os.path.join(HOME, "build", "characters"); os.makedirs(out, exist_ok=True); began = time.time(); bad = []
open(os.path.join(HOME, "build", ".gdignore"), "a").close()
env = dict(os.environ, NUMBA_NUM_THREADS=a.threads, OMP_NUM_THREADS=a.threads, FACES_TURN=a.turn); godot = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
def say(*words): print("%4.0fs" % (time.time() - began), *words, flush=True)
def python(*args, **more): return subprocess.run([sys.executable, *args], cwd=HOME, env={**env, **more}, capture_output=True, text=True)
def must(done, what):
    if done.returncode: sys.exit("%s failed:\n%s" % (what, (done.stdout + done.stderr)[-1800:]))
    return done
def game(*args, size=400, wait=True):
    run = [godot, "--path", HOME, *args]
    if sys.platform.startswith("linux") and not os.environ.get("DISPLAY"): run = ["xvfb-run", "-a", "-s", "-screen 0 %dx%dx24" % (size, size)] + run
    return subprocess.Popen(run, cwd=HOME, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
def drawing(given, *places): return given or next((f for q in places for f in glob.glob(os.path.join(ART, q % name))), None)
sheet, faces = drawing(a.sheet, "guests/%s-sheet.png", "%s-turnaround.png"), drawing(a.faces, "expressions/%s-expressions.png")
def beside(rows, to, wide=1600):
    """Pictures under each other, all as wide."""
    im = [q if isinstance(q, Image.Image) else Image.open(q).convert("RGB") for q in rows if q]; im = [q.resize((wide, round(q.height * wide / q.width)), 3) for q in im]
    o = Image.new("RGB", (wide, sum(q.height for q in im)), "white"); y = 0
    for q in im: o.paste(q, (0, y)); y += q.height
    o.save(to, quality=90); say("look at", to)
def check_face():
    with tempfile.TemporaryDirectory() as tmp:
        f = os.path.join(tmp, "face.npz"); must(python("art/%s.py" % name, "1024", FACE=f), "The face"); found = python("tools/check_face.py", f).stdout; print(found.strip()); bad.extend(re.findall("PROBLEM (.*)", found))
        return [must(python("tools/mouths.py", f, os.path.join(tmp, "%s.png" % t), *t.split("_")), "The mouths") and Image.open(os.path.join(tmp, "%s.png" % t)).convert("RGB").copy() for t in ("0_0", "24_0")]

if a.stage == "shapes":
    with tempfile.TemporaryDirectory() as tmp:
        f = os.path.join(tmp, "s.npz"); must(python("art/%s.py" % name, "1024", SKETCH=f), "The shapes"); must(python("tools/shapes.py", f, f + ".png"), "The picture"); beside([sheet, f + ".png"], "%s/%s-shapes.jpg" % (out, name))
elif a.stage == "face": beside(check_face(), "%s/%s-face.jpg" % (out, name))
turn = open(os.path.join(HOME, "build", ".turn"), "w")  # Several can build at once, but importing and filming take turns.
if a.stage in ("draft", "final"):
    face = check_face(); say("building")
    must(python("art/%s.py" % name, *(["1024"] if a.stage == "draft" else [])), "The model"); say("built"); fcntl.flock(turn, fcntl.LOCK_EX)
    def bring():  # Godot has to be done importing before anything is filmed.
        g = game("--import"); said = g.communicate(timeout=900)[0]
        if "SCRIPT ERROR" in said or "Parse Error" in said: sys.exit(said[-1800:])
    notes = subprocess.run(["git", "diff", "--quiet", "project.godot"], cwd=HOME).returncode == 0; bring(); again = False
    for f in glob.glob(os.path.join(HOME, "models", name, "*.png.import")):  # Textures for a 3D model, squeezed for the graphics card.
        s = old = open(f).read(); s = s.replace("mipmaps/generate=false", "mipmaps/generate=true").replace("compress/mode=0", "compress/mode=2").replace("detect_3d/compress_to=1", "detect_3d/compress_to=0")
        if f.endswith("_normal.png.import"): s = s.replace("compress/normal_map=0", "compress/normal_map=1")
        if s != old: open(f, "w").write(s); again = True
    if again: bring()
    if notes: subprocess.run(["git", "checkout", "-q", "project.godot"], cwd=HOME)  # Importing rewrites it.
    say("imported")
if a.stage in ("draft", "final", "look"):
    fcntl.flock(turn, fcntl.LOCK_EX)
    runs = {k: game("--resolution", "400x400", "--fixed-fps", "24", "--script", "res://tools/character_sheet.gd", "--", name, out, k) for k in ("looks", "talk", "move")}
    for k, g in runs.items():
        said = g.communicate(timeout=600)[0]; bad += re.findall("PROBLEM (.*)", said); errors = re.findall("SCRIPT ERROR.*|Parse Error.*", said)
        if "CHECKED" not in said or errors: bad.append("the %s pictures went wrong: %s" % (k, errors[:2] or said[-500:]))
        for n in re.findall("TRIANGLES (\\d+)", said):
            say(n, "triangles")
            if int(n) > 400000: bad.append("%s triangles is too many for a phone" % n)
    looks = Image.open("%s/%s-looks.png" % (out, name)).convert("RGB"); drawn = Image.open(faces).convert("RGB") if faces else None; rows = [sheet, looks.crop((0, 0, 1600, 400))]
    for r in (0, 1): rows += [drawn.crop((0, drawn.height * r // 2, drawn.width, drawn.height * (r + 1) // 2)) if drawn else None, looks.crop((0, 400 * (r + 1), 1600, 400 * (r + 2)))]
    beside(rows, "%s/%s-board.jpg" % (out, name)); beside(["%s/%s-talk.png" % (out, name), "%s/%s-move.png" % (out, name)], "%s/%s-moving.jpg" % (out, name))
print("\n".join("PROBLEM " + b for b in dict.fromkeys(bad)) if bad else "No problems found. Now look at the pictures: the checks can't see whether it's the same character.")
sys.exit(bool(bad))
