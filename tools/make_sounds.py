"""Makes every sound in the game from scratch, so there is nothing to license.

Run with: python3 tools/make_sounds.py
"""
import math, os, random, struct, wave

RATE = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sounds")
random.seed(15)


def save(name, samples, peak=0.8):
    top = max(abs(s) for s in samples) or 1
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s / top * peak * 32767)) for s in samples))
    return path


def make(seconds, fn):
    n = int(seconds * RATE)
    fade = int(0.004 * RATE)
    return [fn(i / RATE) * min(1, (n - i) / fade) for i in range(n)]


def noise(seconds, soft):
    """Noise with the top rolled off. A smaller `soft` is duller."""
    y = 0; out = []
    for _ in range(int(seconds * RATE)):
        y += (random.uniform(-1, 1) - y) * soft
        out.append(y)
    return out


def sweep(seconds, a, b, decay, wobble=0.0):
    phase = 0; out = []
    for i in range(int(seconds * RATE)):
        t = i / RATE
        f = b + (a - b) * math.exp(-t * decay) + wobble * math.sin(t * 60) * math.exp(-t * 6)
        phase += f / RATE
        out.append(math.sin(phase * math.tau) * math.exp(-t * 7) * min(1, t * 300))
    return out


def mix(*parts):
    """Each part is (samples, start in seconds, loudness)."""
    n = max(int(at * RATE) + len(s) for s, at, _ in parts)
    out = [0.0] * n
    for s, at, loud in parts:
        k = int(at * RATE)
        for i, v in enumerate(s):
            out[k + i] += v * loud
    return out


def pat(low, seconds=0.16):
    n = noise(seconds, 0.12)
    return [math.sin(math.tau * low * i / RATE * (1 + 0.6 * math.exp(-i / RATE * 60))) * math.exp(-i / RATE * 32)
            + n[i] * 1.6 * math.exp(-i / RATE * 55) for i in range(len(n))]


def click(soft, seconds=0.05, decay=120):
    return [v * math.exp(-i / RATE * decay) for i, v in enumerate(noise(seconds, soft))]


def bell(freq, seconds=0.9):
    return make(seconds, lambda t: (math.sin(math.tau * freq * t) + 0.35 * math.sin(math.tau * freq * 4 * t) * math.exp(-t * 14))
                * math.exp(-t * 5) * min(1, t * 400))


def hum(freq, seconds=0.5, up=1.0):
    """A closed-mouth "mm", for Abuela."""
    phase = 0; out = []
    n = int(seconds * RATE)
    for i in range(n):
        k = i / n
        phase += freq * (1 + (up - 1) * k) * (1 + 0.012 * math.sin(i / RATE * 36)) / RATE
        env = min(1, k * 9) * min(1, (1 - k) * 5)
        out.append(env * sum(math.sin(math.tau * phase * h) * a for h, a in ((1, 1), (2, .5), (3, .22), (4, .06))))
    return out


note = lambda n: 440 * 2 ** ((n - 69) / 12)

save("pat", pat(150))
save("deep_pat", pat(95, 0.24))
save("pop", mix((sweep(0.12, 300, 900, 30), 0, 1), (click(0.6), 0, 0.5)), 0.6)
save("move", click(0.25, 0.06, 90), 0.3)
save("no", mix((pat(120), 0, 1), (pat(95), 0.11, 1)), 0.6)
save("snip", mix((click(0.9, 0.05, 90), 0, 1), (click(0.7, 0.07, 70), 0.07, 0.9)), 0.6)
save("stitch", mix((click(0.5, 0.04, 140), 0, 1), (pat(210, 0.08), 0.01, 0.5)), 0.5)
save("paper", [v * math.sin(math.pi * i / (0.35 * RATE)) * (0.6 + 0.4 * math.sin(i / 190)) for i, v in enumerate(noise(0.35, 0.55))], 0.45)
save("fold", mix((click(0.3, 0.16, 26), 0, 1), (pat(130), 0.16, 1.2)), 0.7)
save("boing", sweep(0.5, 240, 130, 7, 70), 0.6)
save("bonk", mix((pat(110, 0.22), 0, 1), (sweep(0.5, 700, 240, 5, 90), 0.02, 0.5)), 0.8)
save("yum", hum(262, 0.55, 1.35), 0.5)
save("hmm", hum(220, 0.6, 0.86), 0.5)
save("eww", hum(196, 0.7, 0.7), 0.5)
save("snore", [v * (0.55 + 0.45 * math.sin(i / RATE * 260)) * math.sin(math.pi * i / (0.9 * RATE)) for i, v in enumerate(noise(0.9, 0.08))], 0.6)
save("chime", mix(*[(bell(note(n)), i * 0.09, 0.8) for i, n in enumerate((67, 71, 74, 79))]), 0.6)
save("fanfare", mix(*[(bell(note(n), 1.4), at, 0.8) for n, at in ((67, 0), (71, .13), (74, .26), (79, .39), (74, .62), (79, .75), (83, .75), (86, .75))]), 0.7)

# The waltz: an original tune, sixteen bars in G, bass on one and chords on two and three.
BEAT = 60 / 126
CHORDS = [(43, (59, 62, 67)), (43, (59, 62, 67)), (50, (60, 62, 66)), (50, (60, 62, 66)),
          (45, (60, 64, 69)), (50, (60, 62, 66)), (43, (59, 62, 67)), (43, (59, 62, 67)),
          (48, (60, 64, 67)), (48, (60, 64, 67)), (43, (59, 62, 67)), (40, (59, 64, 67)),
          (45, (60, 64, 69)), (50, (60, 62, 66)), (43, (59, 62, 67)), (43, (59, 62, 67))]
TUNE = [[(74, 2), (71, 1)], [(74, 1), (79, 2)], [(78, 2), (76, 1)], [(74, 3)],
        [(72, 1), (76, 1), (81, 1)], [(78, 2), (74, 1)], [(79, 2), (83, 1)], [(79, 3)],
        [(84, 2), (79, 1)], [(76, 1), (79, 1), (84, 1)], [(83, 2), (79, 1)], [(76, 3)],
        [(81, 1), (79, 1), (76, 1)], [(78, 1), (76, 1), (74, 1)], [(79, 3)], [(None, 3)]]


def wood(freq, seconds, decay):
    return make(seconds, lambda t: (math.sin(math.tau * freq * t) + 0.25 * math.sin(math.tau * freq * 3.93 * t) * math.exp(-t * 30))
                * math.exp(-t * decay) * min(1, t * 500))


def reed(freq, seconds):
    n = int(seconds * RATE)
    return [min(1, i / 900) * min(1, (n - i) / 1800) * (1 + 0.10 * math.sin(i / RATE * 33)) *
            sum(math.sin(math.tau * freq * h * i / RATE) * a for h, a in ((1, 1), (2.004, .45), (3, .28), (4, .1))) for i in range(n)]


length = int(16 * 3 * BEAT * RATE)
song = [0.0] * length


def put(samples, beat, loud):
    k = int(beat * BEAT * RATE)
    for i, v in enumerate(samples):
        song[(k + i) % length] += v * loud  # Tails wrap round, so the loop has no gap.


for bar, (bass, chord) in enumerate(CHORDS):
    put(wood(note(bass), 0.9, 4), bar * 3, 0.9)
    for beat in (1, 2):
        for n in chord:
            put(wood(note(n), 0.35, 11), bar * 3 + beat, 0.22)
    at = bar * 3
    for n, beats in TUNE[bar]:
        if n:
            put(reed(note(n), beats * BEAT * 0.94), at, 0.2)
            put(wood(note(n + 12), 0.5, 8), at, 0.14)
        at += beats
save("waltz", song, 0.7)

# The disasters.
save("whoosh", [v * math.sin(math.pi * min(1, i / (0.42 * RATE))) ** 2 for i, v in enumerate(noise(0.42, 0.30))], 0.55)
drops = [(sweep(0.16, random.uniform(500, 900), random.uniform(1100, 1700), 26), 0.30 + i * 0.07 + random.uniform(0, .04), 0.22 - i * 0.02) for i in range(8)]
save("splash", mix((pat(70, 0.4), 0, 1.3), ([v * math.exp(-i / RATE * 7) * min(1, i / 500) for i, v in enumerate(noise(0.8, 0.45))], 0.01, 1.7), *drops), 0.85)
save("blub", mix(*[(sweep(0.18, 180 + i * 40, 420 + i * 60, 14), i * 0.16, 0.8) for i in range(3)]), 0.5)
ah = lambda up: [v * min(1, i / 3000) for i, v in enumerate(hum(250, 0.45, up))]
save("ah", ah(1.4), 0.5)
burst = [v * math.exp(-i / RATE * 9) for i, v in enumerate(noise(0.5, 0.7))]
save("achoo", mix((burst, 0, 1.6), (hum(330, 0.4, 0.55), 0.03, 0.55), (pat(90, 0.3), 0, 0.8)), 0.85)
save("gasp", mix(([v * (i / (0.3 * RATE)) for i, v in enumerate(noise(0.3, 0.4))], 0, 0.8), (hum(420, 0.3, 1.3), 0.02, 0.35)), 0.45)

# A slide whistle on the way down, and a very small duck.
save("whistle", [v * min(1, i / 600) * min(1, (0.62 * RATE - i) / 2500) for i, v in enumerate(sweep(0.62, 1500, 330, 2.6, 25))], 0.3)
save("quack", [math.copysign(abs(v) ** 0.5, v) * math.sin(math.pi * min(1, i / (0.2 * RATE))) ** 0.6 for i, v in enumerate(sweep(0.2, 760, 470, 9, 40))], 0.32)

# A dry straw swish, and a soft squeak of cloth on glass.
save("sweep", [v * math.sin(math.pi * min(1, i / (0.22 * RATE))) ** 1.5 * (0.75 + 0.25 * math.sin(i / 60)) for i, v in enumerate(noise(0.22, 0.42))], 0.42)
save("polish", mix(([v * math.sin(math.pi * min(1, i / (0.2 * RATE))) for i, v in enumerate(noise(0.2, 0.2))], 0, 1), (sweep(0.16, 900, 1250, 14), 0.03, 0.10)), 0.32)

# Cleaning: a wet mop, a wrung mop, a spray bottle, and a small brave motor that loops.
save("slosh", mix(([v * math.sin(math.pi * min(1, i / (0.3 * RATE))) ** 2 for i, v in enumerate(noise(0.3, 0.16))], 0, 1.4), (sweep(0.14, 420, 760, 18), 0.05, 0.12)), 0.42)
save("squeeze", mix(([v * math.exp(-i / RATE * 9) for i, v in enumerate(noise(0.45, 0.25))], 0.05, 0.9), (sweep(0.3, 620, 980, 9, 60), 0, 0.3), *[(sweep(0.1, 700 + 90 * i, 1300, 30), 0.26 + i * 0.075, 0.28) for i in range(4)]), 0.5)
save("spritz", [v * min(1, i / 200) * math.exp(-i / RATE * 16) for i, v in enumerate(noise(0.2, 0.8))], 0.36)


def motor(seconds):
    """Whole turns only, and noise that ends where it begins, so it can loop."""
    n = int(seconds * RATE)
    air = noise(seconds + 0.1, 0.22)
    lap = int(0.1 * RATE)
    air = [air[i] * min(1, i / lap) + (air[n + i] * (1 - i / lap) if i < lap else 0) for i in range(n)]
    hum_at = lambda i, turns, loud: loud * math.sin(math.tau * turns * i / n)
    return [hum_at(i, 60, .5) + hum_at(i, 120, .32) + hum_at(i, 181, .16) + hum_at(i, 300, .07) + air[i] * 1.1 for i in range(n)]


save("motor", motor(0.5), 0.4)

# A fingertip over cloth, and over flowers and paper.
save("brush", [v * math.sin(math.pi * min(1, i / (0.26 * RATE))) ** 2 * (0.8 + 0.2 * math.sin(i / 90)) for i, v in enumerate(noise(0.26, 0.13))], 0.4)
save("rustle", mix(*[([v * math.sin(math.pi * min(1, i / (0.09 * RATE))) ** 2 for i, v in enumerate(noise(0.09, 0.34))], k * 0.05 + random.uniform(0, .02), 0.9 - 0.2 * k) for k in range(4)]), 0.34)
