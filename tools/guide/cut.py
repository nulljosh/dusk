#!/usr/bin/env python3
"""Puts the guide video together: the filmed shots, the voice, the witch's face cam, captions and zooms.
uv run --with numpy tools/guide/cut.py FILMS OUT. FILMS holds a.mkv and a.log to d. Writes guide-1080p.mp4, guide-720p.mp4,
guide.vtt, poster.png and sheet.png (a frame every four seconds, to look at)."""
import json, re, subprocess, sys
from pathlib import Path
import numpy as np

here = Path(__file__).parent
sys.path[:0] = [str(here), str(here.parent)]
from art import FONT, RGB
from face import face

films, out = Path(sys.argv[1]), Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
W, H, FPS, RATE = 1280, 720, 60, 48000
script = json.loads((here / "script.json").read_text())


def sound(path, *extra):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, *extra, "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


# --- Where every shot is ---
shots = {}
for log in sorted(films.glob("*.log")):
    for m in re.finditer(r"^SHOT (\w+) (\d+) (\d+)", log.read_text(), re.M):
        shots[m[1]] = (log.stem, int(m[2]), int(m[3]))
game = {p.stem: sound(p) for p in sorted(films.glob("*.mkv"))}


# --- Voice, loudness and captions, a line at a time ---
def phrases(text):
    """The words as they go on screen: tags out, cut at the stops, and never longer than one line."""
    parts = [p.strip() for p in re.split(r"(?<=[.!?,])\s+", re.sub(r"\[[^\]]*\]\s*", "", text)) if p.strip()]
    lines = []
    for p in parts:
        if lines and len(lines[-1]) + len(p) < 25 and lines[-1][-1] == ",":
            lines[-1] += " " + p
            continue
        words, n = p.split(), -(-len(p) // 28)
        while words:  # long ones break into even pieces
            want, piece = len(" ".join(words)) / max(1, n), words.pop(0)
            while words and len(piece) + 1 + len(words[0]) <= max(want + 3, 12):
                piece += " " + words.pop(0)
            lines.append(piece)
            n -= 1
    return lines


def timed(lines, clip):
    """Spreads the phrases over the clip by length, then moves each cut to the nearest breath."""
    hop = RATE // 100
    loud = np.sqrt((clip[: len(clip) // hop * hop].mean(1).reshape(-1, hop) ** 2).mean(1))
    on = loud > max(.012, loud.max() * .06)
    first, last = np.argmax(on) / 100, (len(on) - np.argmax(on[::-1])) / 100
    talk = np.cumsum(on) / max(1, on.sum())
    size = np.cumsum([0] + [len(x) + 2 for x in lines]) / sum(len(x) + 2 for x in lines)
    breaths, start = [], None
    for i, live in enumerate(on):
        if not live and start is None:
            start = i
        if live and start is not None:
            if i - start >= 9 and start / 100 > first:
                breaths.append(((start + i) / 200, i / 100))
            start = None
    cuts = [first]
    for s in size[1:-1]:
        t = np.searchsorted(talk, s) / 100
        near = [b for b in breaths if abs(b[0] - t) < .7 and b[1] > cuts[-1] + .25]
        cuts.append(min(near, key=lambda b: abs(b[0] - t))[1] if near else max(t, cuts[-1] + .25))
    return [(cuts[i], cuts[i + 1] if i + 1 < len(cuts) else last + .25, x) for i, x in enumerate(lines)], loud


tracks, plan, vtt, clock = [], [], ["WEBVTT", ""], 0.0
stamp = lambda s: "%02d:%02d:%06.3f" % (s // 3600, s // 60 % 60, s % 60)
for line in script:
    part, start, count = shots[line["id"]]
    size, wait = count * RATE // FPS, line.get("wait", .1)
    clip = sound(here / "voice" / (line["id"] + ".mp3"))
    level = np.abs(clip).max(1)
    live = clip[level > .02]
    clip *= 10 ** ((-17.5 + line.get("gain", 0)) / 20) / max(1e-4, np.sqrt((live ** 2).mean()))
    says, loud = timed(phrases(line["say"]), clip)
    voice, at = np.zeros((size, 2), np.float32), int(wait * RATE)
    n = min(len(clip), size - at)
    voice[at: at + n] = clip[:n]
    bed = game[part][start * RATE // FPS:][:size]
    bed = np.pad(bed, ((0, size - len(bed)), (0, 0)))
    # The game steps back while she talks.
    hop = RATE // 100
    talking = np.zeros(size // hop + 1, np.float32)
    for a, b, _ in says:
        talking[int((a + wait) * 100): int((b + wait) * 100)] = 1
    talking = np.convolve(np.pad(talking, 12, mode="edge"), np.ones(25) / 25, "same")[12:-12]
    turn = np.interp(np.arange(size) / hop, np.arange(len(talking)), .62 - .36 * talking) * line.get("game", 1)
    tracks.append(np.tanh((voice + bed * turn[:, None]) * 1.05))
    plan.append((line, part, start, count, [(a + wait, b + wait, x) for a, b, x in says], wait, loud / max(1e-4, loud.max())))
    for a, b, x in says:
        vtt += [f"{stamp(clock + a + wait)} --> {stamp(clock + b + wait)}", x, ""]
    clock += count / FPS
(out / "guide.vtt").write_text("\n".join(vtt))
mix = np.concatenate(tracks)
mix[-RATE // 2:] *= np.linspace(1, 0, RATE // 2)[:, None]
(out / "mix.f32").write_bytes(mix.astype(np.float32).tobytes())


# --- Pictures laid over the game ---
def pixels(grid, k):
    a = np.zeros((grid.h, grid.w, 3), np.uint8)
    for (x, y), c in grid.px.items():
        a[y, x] = RGB[c]
    return a.repeat(k, 0).repeat(k, 1)


def words(msg, k=5):
    """A caption: cream letters with a dark edge. Gives colours and where they are solid."""
    msg = msg.upper()
    letters = [FONT.get(c) for c in msg]
    wide = sum(len(x[0]) + 1 if x else 3 for x in letters) + 1
    ink = np.zeros((10, wide + 2), bool)
    x = 2
    for rows in letters:
        if not rows:
            x += 3
            continue
        for y, row in enumerate(rows):
            for i, c in enumerate(row):
                if c == "#":
                    ink[y + 2, x + i] = True
        x += len(rows[0]) + 1
    edge = np.zeros_like(ink)
    for dy in (-1, 0, 1, 2):
        for dx in (-1, 0, 1):
            edge |= np.roll(np.roll(ink, dy, 0), dx, 1)
    rgb = np.where(ink[..., None], np.uint8(RGB["c"]), np.uint8(RGB["k"]))
    return rgb.repeat(k, 0).repeat(k, 1), (ink | edge).repeat(k, 0).repeat(k, 1)


faces, texts = {}, {}


def cam(*key):
    if key not in faces:
        faces[key] = pixels(face(*key), 3)
    return faces[key]


def lay(frame, art, x, y, solid=None):
    h, w = art.shape[:2]
    spot = frame[y: y + h, x: x + w]
    if solid is None:
        spot[:] = art
    else:
        spot[solid] = art[solid]


def zoom(frame, k):
    if k <= 1.001:
        return frame
    w, h = int(W / k), int(H / k)
    x, y = (W - w) // 2, (H - h) // 2
    return frame[(np.arange(H) / k).astype(int) + y][:, (np.arange(W) / k).astype(int) + x]


enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                        "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-i", out / "mix.f32",
                        "-filter_complex", "[0]split[a][b];[a]scale=3840:2160:flags=neighbor,scale=1920:1080:flags=area[big]",
                        "-map", "[big]", "-map", "1", "-c:v", "libx264", "-preset", "medium", "-crf", "19", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out / "guide-1080p.mp4",
                        "-map", "[b]", "-map", "1", "-c:v", "libx264", "-preset", "slow", "-crf", "25", "-maxrate", "3200k", "-bufsize", "6400k", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", out / "guide-720p.mp4"], stdin=subprocess.PIPE)
sheet, done = [], 0
for line, part, start, count, says, wait, loud in plan:
    dec = subprocess.Popen(["ffmpeg", "-v", "error", "-ss", f"{start / FPS:.4f}", "-i", films / f"{part}.mkv", "-frames:v", str(count), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    frame = None
    for i in range(count):
        raw = dec.stdout.read(W * H * 3)
        if len(raw) == W * H * 3:
            frame = np.frombuffer(raw, np.uint8).reshape(H, W, 3)
        t, far = i / FPS, i / count
        k = 1.0
        for a, b, big in line.get("zoom", []):
            if a <= far < b:
                k = 1 + (big - 1) * min(1, (far - a) * count / 7)
        pic = zoom(frame, k).copy()
        mood = line.get("mood", "calm")
        for a, m in line.get("moods", []):
            if far >= a:
                mood = m
        level = loud[min(len(loud) - 1, max(0, int((t - wait) * 100)))] if t >= wait and (t - wait) * 100 < len(loud) else 0
        level = level if i % 6 < 5 else level * .6
        mouth = 2 if level > .42 else 1 if level > .1 else 0
        if line.get("face", True):
            lay(pic, cam(mood, mouth, (done + i) % 210 < 7, int(level > .55), (done + i) // 6 % 8), 18, H - 54 * 3 - 18)
        for a, b, x in says:
            if a <= t < b:
                if x not in texts:
                    texts[x] = words(x)
                art, solid = texts[x]
                pop = 6 if t - a < .05 else 0
                lay(pic, art, (W - art.shape[1]) // 2 + 60, H - 84 + pop, solid)
        enc.stdin.write(pic.tobytes())
        if line["id"] == "blight" and i == count // 2:
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-i", "-", out / "poster.png"], input=pic.tobytes(), check=True)
        if (done + i) % (FPS * 4) == FPS * 2:
            sheet.append(pic[::3, ::3])
    dec.stdout.close(), dec.wait()
    done += count
enc.stdin.close()
if enc.wait():
    sys.exit("the encoder stopped")
(out / "mix.f32").unlink()
while len(sheet) % 5:
    sheet.append(np.zeros_like(sheet[0]))
rows = np.concatenate([np.concatenate(sheet[i: i + 5], 1) for i in range(0, len(sheet), 5)])
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{rows.shape[1]}x{rows.shape[0]}", "-i", "-", out / "sheet.png"], input=rows.tobytes(), check=True)
print("GUIDE DONE", round(done / FPS, 1), "seconds")
