#!/usr/bin/env python3
"""The witch's face cam for the guide video: her room, her headset and her moods, 72 by 54 sprite pixels.
python3 tools/guide/face.py OUT.png draws every mood on one sheet to look at."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))
from art import RGB, Grid, png

W, H = 72, 54
MOODS = ("calm", "happy", "smug", "shock", "worry", "flat", "whisper", "dead")


def room():
    g = Grid(W, H)
    for y in range(H):
        for x in range(W):
            g.set(x, y, "n" if (x // 6 + y // 6) % 2 else "k")
    for y in range(4, 24):  # a window with a moon in it
        for x in range(4, 20):
            g.set(x, y, "l" if x in (4, 19) or y in (4, 23) else "v" if x in (11, 12) else "w" if y > 16 else "v" if y > 11 else "n")
    g.blob(15.5, 9, 2.5, 2.5, "yc")
    for x in range(52, 70):  # a shelf, with a candle, a jar and a very small pumpkin
        g.set(x, 22, "H"), g.set(x, 23, "h")
    for y in range(15, 22):
        for x in range(54, 57):
            g.set(x, y, "c")
    g.set(55, 13, "y"), g.set(55, 12, "a"), g.set(55, 14, "a")
    g.blob(61, 19, 2.6, 3, "mgG"), g.blob(67, 19.4, 2.8, 2.6, "roa")
    g.set(66, 19, "k"), g.set(68, 19, "k")
    return g


def face(mood="calm", mouth=0, blink=False, bob=0, tick=0):
    """mouth: 0 shut, 1 a little, 2 wide."""
    g = room()
    f = Grid(W, H)
    cx = 36
    f.poly([(16, 54), (20, 46), (30, 42), (42, 42), (52, 46), (56, 54)], lambda x, y: "V" if y < 45 else "v")  # shoulders
    f.poly([(32, 42), (40, 42), (36, 50)], "G")
    f.blob(24.5, 36, 4.5, 11, "wwoo"), f.blob(47.5, 36, 4.5, 11, "wwoo")  # hair
    f.blob(cx, 32, 11.5, 11, "tppp")
    for x in range(26, 47):  # a fringe
        for y in range(21, 25 + (x * 7 % 3)):
            f.set(x, y, "o" if x % 4 else "w")
    f.poly([(14, 23), (58, 23), (52, 19), (20, 19)], lambda x, y: "V" if y < 22 else "v")  # brim
    f.poly([(23, 19), (49, 19), (44, 9), (52, 3), (40, 1), (31, 6)], lambda x, y: "v" if x < 31 else "V")
    for x in range(24, 49):
        for y in (16, 17, 18):
            f.set(x, y, "y" if 34 <= x <= 38 and not (x in (35, 36, 37) and y == 17) else "G")
    for x, d in ((22, 1), (49, -1)):  # a headset over a hat, which cannot be comfortable
        for y in range(28, 37):
            for w in range(3):
                f.set(x + w * d if d > 0 else x + w - 1, y, "s" if w else "S")
    for x, y in ((24, 37), (25, 38), (26, 39), (27, 40), (28, 40)):
        f.set(x, y, "S")
    f.set(29, 40, "r"), f.set(29, 39, "r")
    if mood == "dead":
        for ex in (30, 40):
            for i in range(4):
                f.set(ex + i, 30 + i, "k"), f.set(ex + 3 - i, 30 + i, "k")
    else:
        tall = {"shock": 6, "worry": 5, "smug": 2, "flat": 2, "whisper": 3}.get(mood, 4)
        top = {"shock": 28, "smug": 32, "flat": 32, "whisper": 31}.get(mood, 30)
        for ex in (30, 40):
            if blink or mood == "happy" and mouth == 2:
                for i in range(4):
                    f.set(ex + i, 32 + (0 if i in (1, 2) else 1), "k")
                continue
            for i in range(4):
                for j in range(tall):
                    f.set(ex + i, top + j, "c" if mood in ("shock", "worry") and (i in (0, 3) or j in (0, tall - 1)) else "k")
            if mood not in ("shock", "worry", "flat"):
                f.set(ex + 1, top, "c")
    brow = {"shock": (26, 26), "worry": (28, 26), "smug": (30, 27), "flat": (30, 30), "whisper": (28, 28)}.get(mood, (27, 27))
    for i in range(5):
        f.set(29 + i, brow[0] - (i // 3 if mood == "worry" else 0), "w"), f.set(39 + i, brow[1] - ((4 - i) // 3 if mood == "worry" else 0), "w")
    for ex in (28, 43):  # cheeks
        f.set(ex, 35, "o"), f.set(ex + 1, 35, "o")
    if mouth == 0:
        for i in range(6):
            up = {"happy": i in (0, 5), "smug": i > 3, "calm": i in (0, 5)}.get(mood, False)
            down = mood in ("worry", "dead") and i in (0, 5)
            f.set(33 + i, 39 - int(up) + int(down), "h")
    else:
        wide, deep = (4, 2) if mouth == 1 else (6, 4)
        for i in range(wide):
            for j in range(deep):
                f.set(36 - wide // 2 + i, 38 + j, "k" if j < deep - 1 or mouth == 1 else "r")
        if mouth == 2:
            for i in range(1, 5):
                f.set(33 + i, 38, "c")
    if mood in ("shock", "worry"):
        y = 26 + tick % 8
        f.set(49, y, "q"), f.set(49, y + 1, "q"), f.set(50, y + 1, "B")
    f.outline("k")
    for (x, y), c in f.px.items():
        g.set(x, y + bob, c)
    for x in range(W):  # the frame
        g.set(x, 0, "l"), g.set(x, H - 1, "l")
    for y in range(H):
        g.set(0, y, "l"), g.set(W - 1, y, "l")
    return g


if __name__ == "__main__":
    sheet = Grid(W * 4, H * 6)
    for n, mood in enumerate(MOODS):
        for m in range(3):
            for (x, y), c in face(mood, m).px.items():
                sheet.set(x + n % 4 * W, y + (n // 4 * 3 + m) * H, c)
    png(sys.argv[1], sheet.w, sheet.h, lambda x, y: RGB[sheet.px.get((x, y), "k")] + (255,), 4)
