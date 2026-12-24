#!/usr/bin/env python3
"""Makes every sound effect in Lantern Jack from plain waves. No dependencies: python3 tools/sfx.py

Writes art/sfx/*.wav, 22050 Hz mono 16 bit. Low and soft for things that happen often, bright for things you want.
"""
import math, random, struct, wave
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "art/sfx"
RATE = 22050


def tone(secs, start, end=None, shape="square", attack=.004, curve=3.0, vol=.5, wobble=0.0):
    """One note that slides from start to end Hz and fades away."""
    end = end or start
    n, phase, out = int(secs * RATE), 0.0, []
    for i in range(n):
        k = i / n
        f = start * (end / start) ** k * (1 + wobble * math.sin(i / RATE * 40))
        phase = (phase + f / RATE) % 1
        w = {"square": 1 if phase < .5 else -1, "thin": 1 if phase < .22 else -1,
             "tri": 4 * abs(phase - .5) - 1, "sine": math.sin(phase * math.tau)}[shape]
        out.append(w * vol * min(1, i / RATE / attack) * (1 - k) ** curve)
    return out


def noise(secs, start, end, curve=3.0, vol=.5, seed=1):
    """Hiss held in steps, so it sounds like an old console and not like rain."""
    r, n, held, wait, out = random.Random(seed), int(secs * RATE), 0.0, 0.0, []
    for i in range(n):
        k = i / n
        wait -= 1
        if wait <= 0:
            held, wait = r.uniform(-1, 1), RATE / (start * (end / start) ** k)
        out.append(held * vol * (1 - k) ** curve)
    return out


def mix(*parts):
    """Each part is (seconds in, samples)."""
    n = max(int(at * RATE) + len(s) for at, s in parts)
    out = [0.0] * n
    for at, s in parts:
        o = int(at * RATE)
        for i, v in enumerate(s):
            out[o + i] += v
    return out


def notes(freqs, gap, secs, **kw):
    return mix(*[(i * gap, tone(secs, f, **kw)) for i, f in enumerate(freqs)])


# D minor pentatonic, so every sound sits with the others.
D, F, G, A, C = 293.7, 349.2, 392.0, 440.0, 523.3

SOUNDS = {
    "bolt": tone(.09, 880, 330, "tri", vol=.32),
    "nova": mix((0, noise(.22, 5000, 700, vol=.22)), (0, tone(.22, D, D * 2, "tri", vol=.3))),
    "hit": noise(.05, 5200, 1500, vol=.22),
    "die": mix((0, noise(.12, 3000, 500, vol=.24)), (0, tone(.1, 240, 90, "square", vol=.14))),
    "gem": tone(.08, D * 4, D * 4.02, "tri", curve=2, vol=.26),
    "bite": mix((0, tone(.16, 190, 70, "square", vol=.4)), (0, noise(.1, 1800, 300, vol=.35))),
    "heart": notes([F, A, C], .06, .2, shape="tri", vol=.4),
    "magnet": tone(.38, 220, 880, "tri", curve=1.2, vol=.34, wobble=.06),
    "bomb": mix((0, noise(.8, 2600, 90, curve=2.2, vol=.75)), (0, tone(.6, 130, 32, "sine", curve=1.6, vol=.7))),
    "chest": notes([D * 2, F * 2, A * 2, D * 4], .075, .3, shape="thin", vol=.24),
    "level": notes([D, F, A, D * 2], .06, .34, shape="square", vol=.24),
    "pick": mix((0, tone(.12, A, shape="thin", vol=.26)), (.07, tone(.24, D * 2, shape="thin", vol=.28))),
    "evolve": mix((0, notes([D, A, D * 2, F * 2, A * 2, D * 4], .07, .5, shape="thin", vol=.22)), (0, tone(.9, D / 2, shape="tri", vol=.35))),
    "elite": mix((0, tone(.7, 98, 73, "square", curve=1.4, vol=.3, wobble=.02)), (.02, tone(.7, 104, 77, "square", curve=1.4, vol=.22))),
    "warden": mix((0, tone(1.5, D / 4, shape="square", curve=1.2, vol=.3)), (0, tone(1.5, D / 4 * 1.414, shape="square", curve=1.2, vol=.22)), (0, noise(1.2, 700, 60, vol=.5))),
    "warn": notes([A, A], .13, .12, shape="square", curve=1.5, vol=.28),
    "dead": notes([D, C / 2, A / 2, F / 2, D / 2], .13, .42, shape="tri", vol=.42),
    "won": mix((0, notes([D, F, A, D * 2, F * 2, A * 2, D * 4], .11, .9, shape="tri", vol=.26)), (.77, tone(1.6, D, shape="tri", curve=1.5, vol=.3)), (.77, tone(1.6, A, shape="tri", curve=1.5, vol=.22))),
    "burst": mix((0, noise(.3, 3600, 260, vol=.34)), (0, tone(.24, 210, 60, "tri", vol=.34))),
    "toll": mix((0, tone(1.1, D, shape="sine", curve=2.6, vol=.4)), (0, tone(.7, D * 2.76, shape="sine", curve=4, vol=.18)), (0, tone(.4, D * 5.4, shape="sine", curve=5, vol=.1))),
    "root": mix((0, noise(.26, 1500, 200, vol=.4)), (0, tone(.2, 90, 150, "square", vol=.22))),
    "click": tone(.04, A * 2, shape="tri", vol=.25),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, s in SOUNDS.items():
        top = max(map(abs, s))
        assert top <= 1.6, (name, top)
        k = min(1, .92 / top)
        with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
            f.setnchannels(1), f.setsampwidth(2), f.setframerate(RATE)
            f.writeframes(b"".join(struct.pack("<h", int(v * k * 32767)) for v in s))
    print(len(SOUNDS), "sounds,", sum(p.stat().st_size for p in OUT.glob("*.wav")) // 1024, "KB")


main()
