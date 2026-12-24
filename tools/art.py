#!/usr/bin/env python3
"""Draws every sprite in Dusk. No dependencies: python3 tools/art.py

Writes art/*.png, icon.svg and scripts/atlas.gd. --brand also writes docs/brand, --preview DIR writes big copies to look at.
Every sprite is original, drawn here as text or shapes with the 26 colours in PAL. One sprite pixel is always 3 screen pixels.
"""
import math, struct, sys, zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PAL = {
    "k": "1a1030", "n": "2e1f52", "v": "4f3a86", "V": "7d5cc0", "l": "b598ee",
    "w": "8e2f5c", "r": "d9476a", "o": "f4805c", "a": "ffb056", "y": "ffdc7c", "c": "fff4d6",
    "m": "1f4a50", "g": "2f8062", "G": "7cc86c", "M": "cdf28e",
    "b": "255a94", "B": "45a0d8", "q": "74e4e0", "i": "dcfcf4",
    "h": "5f3340", "H": "9c5a48", "t": "d3936a", "p": "f6c79a",
    "s": "4b4a74", "S": "8689b4", "T": "c6cde4",
}
RGB = {k: tuple(bytes.fromhex(v)) for k, v in PAL.items()}


# --- Grids ---

class Grid:
    def __init__(self, w, h):
        self.w, self.h, self.px = w, h, {}

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            if c == ".":
                self.px.pop((x, y), None)
            else:
                self.px[x, y] = c

    def stamp(self, rows, ox, oy):
        for y, row in enumerate(rows):
            for x, c in enumerate(row):
                if c != ".":
                    self.set(ox + x, oy + y, c)

    def blob(self, cx, cy, rx, ry, ramp, test=None):
        """An ellipse lit from the top left. ramp runs dark to light."""
        for y in range(self.h):
            for x in range(self.w):
                dx, dy = (x + .5 - cx) / rx, (y + .5 - cy) / ry
                if dx * dx + dy * dy <= 1 and (test is None or test(x, y)):
                    lit = (-dx * .5 - dy * .85 + 1) / 2
                    self.set(x, y, ramp[min(len(ramp) - 1, max(0, int(lit * len(ramp))))])

    def poly(self, pts, c):
        for y in range(self.h):
            for x in range(self.w):
                px, py, inside = x + .5, y + .5, False
                for (x1, y1), (x2, y2) in zip(pts, pts[1:] + pts[:1]):
                    if (y1 > py) != (y2 > py) and px < (x2 - x1) * (py - y1) / (y2 - y1) + x1:
                        inside = not inside
                if inside:
                    self.set(x, y, c(x, y) if callable(c) else c)

    def mirror(self):
        for (x, y), c in list(self.px.items()):
            if x < self.w / 2:
                self.px[self.w - 1 - x, y] = c

    def outline(self, c="k"):
        edge = {(x + a, y + b) for x, y in self.px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))} - set(self.px)
        for x, y in edge:
            self.set(x, y, c)

    def shift(self, dx, dy, rows=None):
        """Moves everything, or only the rows given."""
        old, self.px = self.px, {}
        for (x, y), c in old.items():
            if rows is None or y in rows:
                self.set(x + dx, y + dy, c)
        for (x, y), c in old.items():
            if rows is not None and y not in rows and (x, y) not in self.px:
                self.px[x, y] = c
        return self


def text(rows, half=False):
    rows = [r for r in rows.split("\n") if r.strip()]
    rows = [r.strip() for r in rows]
    if half:
        rows = [r + r[::-1] for r in rows]
    w = max(map(len, rows))
    assert all(len(r) == w for r in rows), [(i, len(r)) for i, r in enumerate(rows) if len(r) != w]
    g = Grid(w, len(rows))
    g.stamp(rows, 0, 0)
    return g


def framed(g):
    """Room for the outline on every side."""
    out = Grid(g.w + 2, g.h + 2)
    out.px = {(x + 1, y + 1): c for (x, y), c in g.px.items()}
    out.outline()
    return out


SPRITES = {}  # name: [Grid, ...]


# --- Heroes: big heads, big hats, a warm face. 16 wide. ---

LEGS = {
    "stand": ["..khhkkhhk......", "..kkkkkkkk......"],
    "left": ["..khhkkkk.......", "..kkkk.........."],
    "right": [".....kkkkhhk....", "........kkkk...."],
}


def hero(rows):
    """Three frames: stand, left foot, right foot. The body drops a pixel on the stand. A cream rim keeps the hero findable."""
    body = text(rows)
    assert body.w == 16
    out = []
    for foot in ("stand", "left", "right"):
        g, up = Grid(18, body.h + 5), 1 if foot == "stand" else 0
        g.stamp(LEGS[foot], 2, body.h + 1 + up)
        g.px.update({(x + 1, y + 1 + up): c for (x, y), c in body.px.items()})
        g.outline("c")
        out.append(g)
    return out


SPRITES["mage"] = hero("""
    ........kkkk....
    ......kkBBBBk...
    .....kBBBkkBk...
    ....kBBBBk.k....
    ....kBBBBBk.....
    ...kbBBBBBk.....
    ...kbaayaaak....
    .kkbBBBBBBBBkk..
    kbbBBBBBBBBBBBk.
    .kkhpppppppkkk..
    ..kpppkppkppk...
    ..kpppkppkppk...
    ..ktppppppppk...
    ...kTcccccck....
    ..kbBTcccBBbk...
    .kpbBBTcBBBbpk..
    ..kbbBBBBBbbk...
""")
SPRITES["knight"] = hero("""
    .........kkk....
    ......kkkrrrk...
    .....kroorrwk...
    ....kkkkrwwk....
    ...kSTTTTkkk....
    ..kSTTccTTSk....
    .ksSTTTTTTTSk...
    .ksSTTTTTTTSk...
    .ksSkkkkkkkkk...
    .ksSkpkppkpk....
    .ksSkpkppkpk....
    .ksSSkkkkkkk....
    ..ksSSTTTTSk....
    ..krrrrrrrrk....
    .kSwrSTTSrwSk...
    .kpkwSTTSwkpk...
    ..kssSSSSssk....
""")
SPRITES["witch"] = hero("""
    ...kkkk.........
    ..kVVVVkk.......
    ..kvkkVVVk......
    ...k.kVVVVk.....
    .....kVVVVk.....
    ....kvVVVVVk....
    ....kGGMGGGk....
    .kkkvVVVVVVVkkk.
    kvvVVVVVVVVVVVlk
    .kkkoppppppokkk.
    ..kooppkppkok...
    ..kooppkppkok...
    ..koopppppook...
    ..kwoopppprok...
    ..kowvVVVVvok...
    ..kpkvVGGVvkpk..
    ...kvvVVVVvvk...
""")

SPRITES["monk"] = hero("""
    ......kkkkk.....
    ....kkpppppkk...
    ...kpppcpppppk..
    ...kppcppppppk..
    ..khpppppppppk..
    ..khhppppppphk..
    .khhhppppppphk..
    .khhppkppkpphk..
    .khhppkppkpppk..
    ..khtppppppppk..
    ..kkhhhtthhhk...
    ...khthhhhhhk...
    ..kHHkhhhhkHHk..
    .kHHtHkkkkyHHHk.
    .kpkHtHHkyyakpk.
    ..kkHHtkyyyaok..
    ...khHHkkkkkkk..
""")

# --- Enemies: dark outline, one loud colour each, glowing eyes. ---

SPRITES["bat"] = [text(r, True) for r in ("""
    kk......
    kVk...k.
    kVVk.kVk
    kvVVkkVV
    .kvVVVVV
    .kvvVaVV
    ..kkVVVV
    ....kvVc
    .....kkk
    ........
""", """
    ........
    ......k.
    .....kVk
    ..kkkkVV
    kkVVVVVV
    kVVVVaVV
    kvvVVVVV
    kvkkkvVc
    kk...kkk
    ........
""", """
    ........
    ......k.
    .....kVk
    .....kVV
    ..kkkVVV
    .kVVVaVV
    kVVvVVVV
    kVvkkvVc
    kvk..kkk
    kk......
""")]


def walker(top, feet, half=True):
    """Two steps: each lifts one foot, and the body leans up a pixel on the second."""
    out = []
    for i, f in enumerate(feet):
        g = text(top, half)
        full = Grid(g.w, g.h + 3)
        full.stamp(f, 0, g.h)
        full.px.update({(x, y + (i % 2)): c for (x, y), c in g.px.items()})
        out.append(full)
    return out


SPRITES["ghoul"] = walker("""
    ...kkkk
    .kkGGGG
    kgGMGGG
    kgGGGGG
    kgyyGGG
    kgyrGGG
    kggGGGG
    .kgGkkk
    .kkGkck
    kGgkkkk
    kGkwrrr
    kgkwwrr
    .kkwkww
""", [["..kggkkggk....", "..kkkkkggk....", "......kkkk...."], ["..............", "....kggkkggk..", "....kggkkkkk.."]])
SPRITES["bones"] = walker("""
    ..kkkkk
    .kccccc
    kTccccc
    kTccccc
    kckkkcc
    kckrkcc
    kTkkkck
    .kTcccc
    ..kckck
    ..kkkkk
    .kTkTTc
    kck.kkk
    kTkkTTc
    .k..kkk
""", [["...kckkckk....", "...kTkkck.....", "...kkk.kk....."], ["..............", "....kkckkck...", ".....kckkTk..."]])
SPRITES["bones"] = [g for g in SPRITES["bones"]]
for g in SPRITES["bones"]:  # bone sits below the hero in brightness
    g.px = {(x, y): {"T": "S", "c": "c" if y < 3 and 3 < x < 8 else "T"}.get(c, c) for (x, y), c in g.px.items()}
SPRITES["brute"] = walker("""
    .kk.......
    kck.......
    kTck.kkkkk
    kTTckrrooo
    .kkkrroooo
    ..kwrrrrrr
    ..kwrkkrrr
    ..kwryykrr
    ..kwwrrrrr
    .kkkwkkkkk
    krrkwkckck
    krrrkwkkkk
    kwrrrkwwrr
    kwwrrkwrrr
    .kkkrkwrrr
    ..krrkwwrr
    ..kkkkwwww
""", [["....khhhkk..khhk....", "....kkkkk...khhk....", "............kkkk...."], ["....................", "....khhkk..khhhk....", "....khhk...kkkkk...."]])


def jack(step):
    """The Lantern Jack: a scarecrow with a carved, lit head. Drops a chest."""
    g = Grid(36, 36)
    for x in range(8, 28):  # ragged cloak
        hem = 32 + (x * 7 + step * 3) % 4 - abs(x - 18) // 5
        for y in range(18, hem):
            half = 5 + (y - 18) * .5
            if abs(x + .5 - 18) < half:
                g.set(x, y, "w" if x > 20 or (x + y // 6) % 5 == 0 else "r" if x < 17 and (x * 3) % 7 < 3 else "w")
    for side in (0, 1):  # straw arms
        lift = 1 if side == step else -1
        pts = [(12, 20), (3, 23 + lift), (3, 26 + lift), (12, 24)]
        if side:
            pts = [(36 - x, y) for x, y in pts]
        g.poly(pts, "w")
        for n in range(3):
            x = 1 if n != 1 else 0
            g.set(35 - x if side else x, 22 + lift + n * 2, "y")
            g.set(34 - x if side else x + 1, 22 + lift + n * 2, "a")
            g.set(33 - x if side else x + 2, 23 + lift + n, "a")
    g.blob(18, 12 + step, 13.2, 9.6, "Hooaa")
    for dx in (-8, -3, 3, 8):  # ribs
        for y in range(4, 21):
            x = int(18 + dx * math.sqrt(max(0, 1 - ((y - 12) / 9.6) ** 2)) + (.5 if dx > 0 else -.5))
            if g.px.get((x, y + step)) in ("o", "a"):
                g.set(x, y + step, "o" if g.px[x, y + step] == "a" else "H")
    g.stamp([".gg.", "gGg.", ".gGg"], 16, 1 + step)
    eye = ["k....", "kkk..", "kyykk", "kcyyk", ".kkkk"]
    g.stamp(eye, 9, 8 + step)
    g.stamp([r[::-1] for r in eye], 22, 8 + step)
    g.stamp(["k..............k", "kkk..kkkk..kkkk.", "kyykkyyyykkyyyk.", ".kkyyykkyyyykk..", "...kkkkkkkkk...."], 10, 14 + step)
    return framed(g)


SPRITES["elite"] = [jack(0), jack(1)]


def warden(step):
    """The Warden: a horned jailer with the sun locked in its chest."""
    W, H = 54, 50
    g = Grid(W, H)
    cx = W // 2
    g.poly([(11, 16), (cx, 12), (cx, 47), (5 - step, 46), (8, 40), (4, 34)], lambda x, y: "n" if (x + y // 9) % 6 else "v")  # cape
    g.poly([(17, 38), (24, 38), (24, 48 - step), (15, 48 - step)], lambda x, y: "v" if x < 20 else "n")  # leg
    g.blob(cx, 29, 14, 12, "nvvVV")  # body
    g.blob(9.5, 21 + step, 8, 6.5, "nvVVl")  # shoulder
    g.poly([(4, 18 + step), (1, 10 + step), (9, 15 + step)], "T")  # spike
    g.poly([(4, 26), (11, 26), (10, 37), (5, 37)], lambda x, y: "V" if x < 7 else "v")  # arm
    g.blob(7, 39, 4.5, 4, "sSST")  # fist
    # helm
    g.poly([(17, 6), (cx, 3), (cx, 20), (20, 19), (16, 13)], lambda x, y: "l" if x + y < 25 else "V" if x + y < 33 else "v")
    g.poly([(18, 9), (11, 9), (7, 0), (9, 0), (14, 5), (19, 5)], lambda x, y: "c" if y < 4 else "T" if y < 7 else "S")  # horn
    g.stamp(["kkkkkkkkk", ".kkrrokkk", "..kkkkkkk"], 17, 10)
    g.stamp(["k", "k", "k", "k"], cx - 1, 14)
    g.mirror()
    # the caged sun
    g.blob(cx, 30, 8.2, 8.2, "kk")
    g.blob(cx, 30, 6.8, 6.8, "aayyc" if step else "oaayy")
    for x in (cx - 5, cx - 2, cx + 1, cx + 4):
        for y in range(22, 38):
            if (x + .5 - cx) ** 2 + (y + .5 - 30) ** 2 < 60:
                g.set(x, y, "k")
    for x in range(cx - 8, cx + 8):
        if (x + .5 - cx) ** 2 < 62:
            g.set(x, 30, "k")
    return framed(g)


SPRITES["warden"] = [warden(0), warden(1)]

# --- The Marsh ---

SPRITES["ranger"] = hero("""
    ......kkkk......
    ....kkGGGGkk....
    ...kGGGMGGGGk...
    ..kGGMGGGGGGgk..
    ..kGMGGGGGGGgk..
    ..kGGGkkkkkGgk..
    ..kGGkpppppkgk..
    ..kGkppppppkgk..
    ..kGkpkppkpkgk..
    ..kgkpkppkpkgk..
    ..kgkppppppkgk..
    ...kgkttttkgk...
    ..kkggaaaaggkk..
    ..kgGggyagggGk..
    .kpkgGggggGgkpk.
    ..kkhhhhhhhhkk..
    ...kgGgggGggk...
""")

SPRITES["croaker"] = [text(r, True) for r in ("""
    ........
    ..kkk...
    .kcckk..
    .kckkrkk
    .krrrrrr
    kwrorrrr
    kwrrrrrr
    kwwkkkkk
    kkwwoooo
    krkwwooo
    krrkkkkk
    kkkk....
""", """
    ..kkk...
    .kcckk..
    .kckkrkk
    .krrrrrr
    kwrorrrr
    kwrrrrrr
    kwwkkkkk
    .kwwoooo
    kkkwwooo
    krk.kkkk
    kwk.....
    kk......
""")]
SPRITES["wisp"] = [text(r) for r in ("""
    .....k......
    ....klk.k...
    ....kllklk..
    ...kllkkk...
    ..kllllk....
    .kVllllVk...
    .kVlcclVk...
    kVlkccklVk..
    kVlkccklVk..
    kVlccccVVk..
    .kVlkklVk...
    ..kVVVVk....
    ...kkkk.....
""", """
    ...k........
    ..klk.k.....
    ..kllklk....
    ...kkllk....
    ....kllllk..
    ...kVllllVk.
    ...kVlcclVk.
    ..kVlkccklVk
    ..kVlkccklVk
    ..kVVccccVVk
    ...kVlkklVk.
    ....kVVVVk..
    .....kkkk...
""")]
SPRITES["mudling"] = [text(r, True) for r in ("""
    ........
    .....kkk
    ...kkttt
    ..kHtttH
    .kHttHHH
    .kHHHHHH
    khHykHHH
    khHkkHHH
    khHHHHkk
    khhHHHkw
    .khhhHHH
    ..kkkkkk
""", """
    ........
    ........
    ....kkkk
    ..kktttt
    .kHttHHH
    kHHHHHHH
    khHykHHH
    khHkkHHH
    khHHHHkk
    khhHHHkw
    khhhhHHH
    .kkkkkkk
""")]
SPRITES["mudlet"] = [text(r, True) for r in ("""
    ...kk
    .kktt
    kHttH
    kHykH
    khHHk
    khhHH
    .kkkk
""", """
    .....
    ..kkk
    .kttt
    kHykH
    khHHk
    khhHH
    kkkkk
""")]
SPRITES["snag"] = walker("""
    ..kk......
    .kGgk.kk..
    ..kkhkHHkk
    ....khtHHH
    ...khHtHHH
    ...khHHHhH
    ..kkhkkHHH
    .kHkhMkkHH
    kHhkhMMkHH
    kHkkhHHHHh
    khk.khkkkk
    khk.khHkck
    .k..khHkkk
    ....khhHHH
    ....khhHhH
    ...kkhhhHh
""", [["....khhkkk.khhk.....", "...khhk.....khhk....", "...kkk.......kkk...."], ["....................", "....khhk.kkkhhk.....", "....khhk....khhk...."]])


def toad(step):
    """The Toad King: wide, crowned, and full. Drops a chest."""
    g = Grid(40, 34)
    g.blob(20, 21, 18, 12, "mggGG")
    g.blob(20, 25, 12, 7.5, "gGMM")
    for sx in (-1, 1):
        g.blob(20 + sx * 10, 10 + step, 5, 5, "gGGM")
        g.blob(20 + sx * 10, 10 + step, 3, 3, "cc")
        g.poly([(20 + sx * 10 - 1, 9 + step), (20 + sx * 10 + 2, 9 + step), (20 + sx * 10 + 2, 12 + step), (20 + sx * 10 - 1, 12 + step)], "k")
        x = 20 + sx * 14
        g.blob(x, 30, 5.5, 3.4, "mgG")
        for i in (-3, 0, 3):
            g.set(x + i, 33, "M")
    for x in range(9, 31):  # a wide mouth
        g.set(x, 19 + (1 if 12 < x < 27 else 0) + (1 if x in range(15, 25) else 0), "k")
    for x, y in ((6, 20), (9, 25), (33, 19), (31, 26), (12, 14), (27, 14)):  # warts
        g.set(x, y, "M"), g.set(x + 1, y, "g")
    g.stamp(["y...y...y", "ay.yyy.yo", "ayyycyyyo", "aayyryyoo"], 16, 4 + step)
    return framed(g)


SPRITES["toad"] = [toad(0), toad(1)]


def ferryman(step):
    """The Ferryman: a hood, a long pole and a lamp, standing in a boat."""
    g = Grid(60, 58)
    # robe
    g.poly([(22, 18), (38, 18), (45, 46), (15, 46)], lambda x, y: "b" if x < 24 + (y - 18) * .1 else "n" if (x * 5 + y // 7) % 11 < 2 else "s" if x > 36 else "v")
    g.blob(30, 15 + step, 10, 11, "nvvVV")  # hood
    g.blob(30.5, 17 + step, 6.6, 7.6, "kk")
    g.poly([(26, 15 + step), (29, 16 + step), (29, 18 + step), (26, 17 + step)], "q")
    g.poly([(35, 15 + step), (32, 16 + step), (32, 18 + step), (35, 17 + step)], "q")
    # boat, over the hem
    g.poly([(0, 38), (7, 43), (53, 43), (60, 38), (55, 54), (48, 57), (12, 57), (5, 54)], lambda x, y: "t" if y < 45 else "H" if y < 50 else "h")
    for y in (47, 52):
        for x in range(6, 54):
            if (x + y) % 13:
                g.set(x, y, "h" if y < 50 else "k")
    # pole and lamp
    for y in range(4, 48):
        g.set(50, y, "t"), g.set(51, y, "h")
    g.poly([(43, 4), (52, 4), (52, 6), (43, 6)], "t")
    g.poly([(40, 8 + step), (47, 8 + step), (48, 17 + step), (39, 17 + step)], lambda x, y: "c" if 41 < x < 45 and y < 14 + step else "q" if y < 15 + step else "B")
    g.poly([(39, 6 + step), (48, 6 + step), (48, 8 + step), (39, 8 + step)], "S")
    # sleeves and hands
    g.poly([(36, 23), (49, 26 + step), (49, 32 + step), (37, 31)], lambda x, y: "V" if y < 27 else "v")
    g.poly([(48, 26 + step), (54, 26 + step), (54, 31 + step), (48, 31 + step)], "T")
    g.poly([(23, 23), (13, 32), (16, 37), (25, 32)], lambda x, y: "V" if x < 18 else "v")
    g.poly([(11, 32), (16, 32), (16, 37), (11, 37)], "T")
    return framed(g)


SPRITES["ferryman"] = [ferryman(0), ferryman(1)]

# The Orchard: fruit that fell and got up again.
SPRITES["windfall"] = walker("""
    ......kH
    .kkk..kH
    kGGgkkkk
    .kgkrrkk
    .kkrrrrr
    .krorrrr
    krorrrrr
    krrrkkrr
    krrrkykr
    krrrrkkr
    kwrrrrrr
    kwwrrkck
    .kwwrrkk
    ..kkwwww
""", [["....khkkhk......", "....kkkkhk......", "......kkkk......"], ["................", "......khkkhk....", "......khkkkk...."]])
for g in SPRITES["windfall"]:  # one leaf, not two
    for x in range(8, 16):
        for y in range(0, 5):
            if g.px.get((x, y)) in ("G", "g") or (x > 10 and y < 3 and g.px.get((x, y)) == "k"):
                g.px.pop((x, y))
SPRITES["wasp"] = [text(r) for r in ("""
    ....kkk.kkk.....
    ...kiTTkiTTk....
    ...kTTTkTTSk....
    ....kTTkTSk.....
    .....kkkkkkkk...
    ..kkkokkokoook..
    .kokkokkokokkok.
    kkokkokkokokyok.
    .kokkokkokoook..
    ..kkkokkokkkk...
    .....kkkk.k.k...
""", """
    ................
    ................
    ................
    .....kkkkkkkk...
    ..kkkokkokoook..
    .kokkokkokokkok.
    kkokkokkokokyok.
    .kokkkkkkkoook..
    ..kkkiTkiTkkk...
    ...kiTTkTTSk....
    ....kkk.kkk.....
""")]
SPRITES["bushel"] = walker("""
    ....kkkkkk
    ..kkrrkorr
    .krorrkrrr
    .krrrwkrrw
    kkkkkkkkkk
    kttttttttt
    kHHHHHHHHH
    kkkkkkkkkk
    .kHthHthHt
    .khkkkhtHh
    .kHkykHhtH
    .kthkkthHt
    .khHthHhkk
    ..kHthHkcy
    ..khHhhHkk
    ..kkkkkkkk
""", [["....khhhkk..khhk....", "....kkkkk...khhk....", "............kkkk...."], ["....................", "....khhkk..khhhk....", "....khhk...kkkkk...."]])


def rootling(step):
    """A stump that pulled itself up. Rings on top, moss light in the eyes."""
    g = Grid(30, 27)
    for i, (x, w) in enumerate(((1, 6), (8, 5), (16, 5), (23, 6))):  # roots for legs
        up = 2 if i % 2 == step else 0
        g.poly([(x + 1, 19), (x + w - 1, 19), (x + w, 26 - up), (x, 26 - up)], "h" if i > 1 else "H")
    g.poly([(5, 5), (25, 5), (27, 21), (3, 21)], lambda x, y: "t" if x < 8 - y // 9 else "h" if x > 20 else "h" if (x * 5 + y // 6) % 9 == 0 else "H")
    g.blob(15, 5, 10, 4, "Httpp")
    g.blob(15, 5, 5.5, 2, "HH")
    g.blob(15, 5, 3.4, 1.1, "pp")
    for x in (8, 18):
        g.stamp(["kkkkk", "kMMck", ".kkk."] if x < 15 else ["kkkkk", "kcMMk", ".kkk."], x - 1, 11)
    g.stamp(["k.k..k..k.k", "kkkkkkkkkkk", ".kMkMMkMkk.", "..kkkkkkk.."], 9, 16)
    g.stamp([".GG.", "GMGg", ".gg.", "..k."], 23, 0 + step)
    return framed(g)


SPRITES["rootling"] = [rootling(0), rootling(1)]


def queen(step):
    """The Wasp Queen: striped, crowned, always beating the air. Drops a chest."""
    g = Grid(46, 40)
    lift = 0 if step else 5
    for sx in (-1, 1):  # two pairs of wings
        g.blob(23 + sx * 13, 13 + lift, 9.5, 7 if step else 4.5, "STTii")
        g.blob(23 + sx * 11, 21 + lift // 2, 7, 4, "SSTT")
    g.blob(23, 27, 8.5, 11.5, "Hrooa")
    for y in range(16, 40):
        if (y // 3) % 2:
            for x in range(14, 33):
                if (x, y) in g.px and g.px[x, y] in "Hrooa":
                    g.set(x, y, "n")
    g.poly([(21.5, 37), (24.5, 37), (23, 40)], "c")
    g.blob(23, 13, 8.5, 6.5, "Hrooa")
    for sx in (-1, 1):
        g.poly([(23 + sx * 6, 10), (23 + sx * 2, 13), (23 + sx * 3, 16), (23 + sx * 7, 15)], "k")
        g.set(23 + sx * 4 - (sx < 0), 14, "M"), g.set(23 + sx * 5 - (sx < 0), 14, "c")
    g.stamp(["k.kk.k", ".k..k."], 20, 17)
    g.stamp(["l...l...l", "lV.lll.lV", "lllclclll", "VllVllVlV"], 19, 3 + step)
    return framed(g)


SPRITES["queen"] = [queen(0), queen(1)]


def oldtree(step):
    """The Old Tree: a split trunk for a face, fruit it never let go of, roots that walk."""
    g = Grid(70, 62)
    for i, (x, w) in enumerate(((10, 11), (22, 8), (39, 8), (49, 11))):  # roots
        up = 2 if i % 2 == step else 0
        lean = -5 if i == 0 else 5 if i == 3 else 0
        g.poly([(x + 2, 48), (x + w - 2, 48), (x + w + lean, 61 - up), (x + lean, 61 - up)], lambda a, b, i=i: "h" if i > 1 or (a + b) % 7 == 0 else "H")
    g.poly([(24, 20), (46, 20), (50, 52), (20, 52)], lambda x, y: "t" if x < 25 - (y - 20) * .12 else "h" if x > 42 + (y - 20) * .08 else "h" if (x * 3 + y // 9) % 8 == 0 else "H")
    for sx in (-1, 1):  # arms, ending in twigs
        sway = step if sx > 0 else 1 - step
        pt = lambda x, y: (35 + sx * x, y)
        g.poly([pt(12, 27), pt(27, 20 + sway * 2), pt(28, 23 + sway * 2), pt(13, 34)], "H" if sx < 0 else "h")
        for a, b in ((33, 14), (34, 21), (32, 27)):
            g.poly([pt(25, 20 + sway * 2), pt(a, b + sway * 2), pt(a, b + 2 + sway * 2), pt(25, 23 + sway * 2)], "H" if sx < 0 else "h")
    for x, y, a, b in ((20, 14, 13, 9), (50, 14, 13, 9), (35, 9, 17, 9), (28, 17, 11, 6), (43, 17, 11, 6)):  # leaves
        g.blob(x, y + (step if x != 35 else 0), a, b, "mmggG")
    for x, y in ((12, 15), (22, 9), (31, 15), (40, 6), (47, 16), (56, 12), (36, 20)):  # fruit
        g.stamp([".k.", "ror", "rrw", ".w."], x, y + (step if x != 40 else 0))
    for sx in (-1, 1):  # eyes: hollows with embers in them
        x = 35 + sx * 7
        g.poly([(x - 4, 28 - sx * 0), (x + 4, 28), (x + 3.5, 35), (x - 3.5, 35)], "k")
        g.poly([(x - 2, 30), (x + 2, 30), (x + 2, 33), (x - 2, 33)], lambda a, b: "c" if b < 31 else "o")
    g.poly([(25, 26), (33, 29), (33, 31), (25, 28)], "h")
    g.poly([(45, 26), (37, 29), (37, 31), (45, 28)], "h")
    g.poly([(26, 39), (44, 39), (41, 48), (29, 48)], "k")  # the split
    for x in range(27, 43):
        for y in range(41, 47):
            if (x * 3 + y * 5) % 7 < 3 and g.px.get((x, y)) == "k":
                g.set(x, y, "o" if y < 44 else "r")
    for x in (28, 33, 38):
        g.poly([(x, 39), (x + 3, 39), (x + 1.5, 43)], "t")
        g.poly([(x + 1, 48), (x + 4, 48), (x + 2.5, 44)], "H")
    return framed(g)


SPRITES["oldtree"] = [oldtree(0), oldtree(1)]


def root(stage):
    """What comes up when the Old Tree reaches for you: a tip, then the whole claw."""
    g = Grid(24, 26)
    tall = (8, 24, 15)[stage]
    for x, h, lean in ((5, .7, -2), (12, 1, 1), (18, .75, 3)):
        top = 25 - tall * h
        g.poly([(x - 2.5, 26), (x + 2.5, 26), (x + lean + .8, top), (x + lean - .2, top)], lambda a, b, x=x: "t" if a < x else "H" if (a + b) % 5 else "h")
    return framed(g)


SPRITES["root"] = [root(0), root(1), root(2)]

# --- Pickups ---

SPRITES["gem"] = [text(r) for r in ("""
    ...k...
    ..kik..
    .kiqqk.
    kiqqqBk
    kqqqBBk
    .kqBBk.
    ..kBk..
    ...k...
""", """
    ...k...
    ..kik..
    .kiiqk.
    kiiqqqk
    kqqqqBk
    .kqqBk.
    ..kqk..
    ...k...
""")]


def recolour(name, swap):
    out = []
    for g in SPRITES[name]:
        n = Grid(g.w, g.h)
        n.px = {p: swap.get(c, c) for p, c in g.px.items()}
        out.append(n)
    return out


BIG = """
    ...kkkkk...
    ..kiiqqBk..
    .kiiqqqqBk.
    kiiqqqqqBBk
    kkkkkkkkkkk
    kqiqqqqBBbk
    .kqiqqBBbk.
    ..kqiqBbk..
    ...kqBbk...
    ....kbk....
    .....k.....
"""
SPRITES["gem_big"] = [text(BIG), text(BIG.replace("kiiqqBk", "kiiiqqk"))]
SPRITES["gem_big"] = recolour("gem_big", {"i": "c", "q": "M", "B": "G", "b": "g"})
SPRITES["gem_huge"] = [text(BIG)]
SPRITES["gem_huge"] = recolour("gem_huge", {"i": "c", "q": "l", "B": "V", "b": "v"})
SPRITES["heart"] = [text("""
    ..kkk.kkk..
    .krrokrrrk.
    krocorrrrrk
    krocrrrrrwk
    krorrrrrrwk
    .krrrrrrwk.
    ..krrrrwk..
    ...krrwk...
    ....kwk....
    .....k.....
""")]
SPRITES["magnet"] = [text("""
    .kkkk.kkkk.
    kTcTk.kTcTk
    kSTTk.kSTTk
    kkkkk.kkkkk
    kBBbk.kBBbk
    kBBbk.kBBbk
    kBBBkkkBBbk
    kbBBBBBBBbk
    .kbBBBBBbk.
    ..kbbbbbk..
    ...kkkkk...
""")]
SPRITES["bomb"] = [text(r) for r in ("""
    ........ky.
    .......kaok
    ....kkkHk..
    ...ksssk...
    ..kssssskk.
    .ksSSssssk.
    .kSTSssssk.
    .kSSssssnk.
    .ksssssnnk.
    ..kssnnnk..
    ...kkkkk...
""", """
    .......y.y.
    ........cay
    ....kkkHky.
    ...ksssk...
    ..kssssskk.
    .ksSSssssk.
    .kSTSssssk.
    .kSSssssnk.
    .ksssssnnk.
    ..kssnnnk..
    ...kkkkk...
""")]
SPRITES["keg"] = [text("""
    ....kkkkk...
    ..kkHtttHkk.
    .kHtHHHHHthk
    .kSSTTTSSSsk
    .kHtHHoHHhhk
    .kHtHoaoHhhk
    .kHtHoyoHhhk
    .kHtHHoHHhhk
    .kSSTTTSSSsk
    .khHHHHHHhhk
    ..kkhhhhhkk.
    ....kkkkk...
""")]
SPRITES["keepsake"] = [text("""
    ...kkkkk...
    ..kaaaaok..
    .kaykkkaok.
    .kak...kok.
    kkkkkkkkkkk
    kpccccccctk
    kcrrcccrrtk
    kcrrrrrrrtk
    kccrrrrrctk
    kcccrrrcctk
    kttttttttHk
    .kkkkkkkkk.
""")]
# In the order of KEEPSAKES in rules.gd.
for i, rows in enumerate((
    """
    .........kk
    ........kTk
    .......kSTk
    ......kTTk.
    .....kSkk..
    ....kTTk...
    ...kSkk....
    ..kTTk.....
    .kSkk......
    kTTk.......
    kkk........
""",
    """
    ....kkk....
    ...kiqik...
    ...kqBqk...
    ....kkk....
    ..kkyyykk..
    .kyakkkaak.
    kyak...kaok
    kyak...kaok
    kyak...kaok
    .kaakkkaok.
    ..kkoookk..
""",
    """
    .....k.....
    ....kck....
    ...kcTck...
    ..kccTcck..
    .kcccTccck.
    kkkkkkkkkkk
    kcTcccccTck
    .kcTTTTTck.
    ..kSSSSSk..
    ...kkkkk...
""",
    """
    ..kkkkk....
    ..ktHHk....
    ..kHHhk....
    ..ktHhk....
    ..kHHhk....
    ..ktHhkkk..
    ..kHHHHHhk.
    ..ktHHHHHhk
    ..khhhhhhhk
    ..kkkkkkkkk
""",
    """
    ..kkkkk....
    .kyyyaak...
    kyakkkaok..
    kyak.kaok..
    kyakkkaok..
    .kaaaaok...
    ..kkaok....
    ...kaokkk..
    ...kaaaok..
    ...kaokk...
    ...kaaaok..
    ...kkkkk...
""",
    """
    ..kkkkkkk..
    ..kTTTSSk..
    ..kkkkkkk..
    .kicqqqqik.
    kioaaqoaaqk
    kiaaoiaaoqk
    kioaaaoaaqk
    kiaoaaaoaqk
    kioaaoaaaqk
    .kqqqqqqBk.
    ..kkkkkkk..
""",
    """
    ....kkk....
    ...ktptk...
    ...kHtHk...
    ...ktptk...
    ...kHtHk...
    ...ktptk...
    ..kkHtHkk..
    ..krrrrwk..
    ..kkkkkkk..
    ...kt.tk...
    ..kt.t.tk..
""",
    """
    .kkkkkkkk..
    kpcccccctk.
    .kcSSSSck..
    .kcrrrrck..
    .kcSSScck..
    .kcrrrcck..
    .kcSSSSck..
    .kcrrrrck..
    .kcaaaack..
    .kpcccccck.
    ..kkkkkkkk.
""",
)):
    SPRITES[f"kept_{i}"] = [text(rows)]
SPRITES["chest"] = [text("""
    ..kkkkkkkkkk..
    .kttHHHHHHHHk.
    ktHHHHHHHHHHhk
    ktHHHHHHHHHHhk
    kaaaaayyaaaaok
    kkkkkkyckkkkkk
    ktHHHkyakHHHhk
    kHHHHHkkHHHHhk
    kHHHHHHHHHHHhk
    kaaaaaaaaaaaok
    khhhhhhhhhhhhk
    .kkkkkkkkkkkk.
""")]

# --- Weapons: all warm light, so nothing of yours is ever mistaken for a threat. ---

def turns(*grids):
    """Quarter turns only. Rotating a sprite by any other angle breaks the pixel grid."""
    out = []
    for q in range(4):
        for g in grids:
            for _ in range(q):
                n = Grid(g.h, g.w)
                n.px = {(g.h - 1 - y, x): c for (x, y), c in g.px.items()}
                g = n
            out.append(g)
    return out


SPRITES["bolt"] = turns(text("""
    .....aaa..
    ..aaayyyy.
    oaayyyccca
    aayyyccccy
    oaayyyccca
    ..aaayyyy.
    .....aaa..
"""), text("""
    oa.......
    aaaa.....
    .aayya...
    .ayyyyya.
    ..yyyccya
    ..ayccccy
    ...yccccy
    ...aycccy
    .....yyya
"""))
SPRITES["ember"] = [text(r) for r in ("""
    ..kkkk..
    .krrrrk.
    krrllrrk
    krlcclrk
    krlcclrk
    krrllrrk
    .krrrrk.
    ..kkkk..
""", """
    ..kkkk..
    .kwrrwk.
    kwrrrrwk
    krrllrrk
    krrllrrk
    kwrrrrwk
    .kwrrwk.
    ..kkkk..
""")]
SPRITES["spark"] = [text("""
    ..oo...
    .oaao..
    oaycao.
    oaccyao
    .oayao.
    ..oao..
    ...o...
""")]
SPRITES["blade"] = turns(text("""
    ....kkkk....
    ..kkccTTkk..
    .kcccTTSSSk.
    .kccTkkkkSSk
    kccTk....kSk
    kcTk......kk
    kcTk........
    kcTSk.......
    .kTSSk......
    .kTSSk......
    ..kkSk......
    ....kk......
"""))

# --- Effects ---

def ring(size, r, thick, c):
    g = Grid(size, size)
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + .5 - size / 2, y + .5 - size / 2)
            if r - thick < d <= r:
                g.set(x, y, c(x, y) if callable(c) else c)
    return g


SPRITES["puff"] = [ring(14, 4.5, 9, "c"), ring(14, 6, 3.4, lambda x, y: "c" if y < 7 else "l"), ring(14, 6.8, 1.6, lambda x, y: "l" if (x + y) % 5 else "."), ring(14, 7, 1.2, lambda x, y: "V" if (x * 3 + y) % 7 < 2 else ".")]
for n, w, h in (("shadow_s", 12, 4), ("shadow_m", 18, 6), ("shadow_l", 32, 9), ("shadow_xl", 48, 12)):
    g = Grid(w, h)
    g.blob(w / 2, h / 2, w / 2, h / 2, "k")
    SPRITES[n] = [g]

# --- Upgrade icons. Bolt, blades and heart reuse the shape you see in play. ---

SPRITES["icon_bolt"] = [text("""
    ......kkkk..
    .....kyyak..
    ....kyyak...
    ...kyyak....
    ..kccyykkk..
    ..kkkcyyak..
    ....kyyak...
    ...kyyak....
    ...kyak.....
    ..kyak......
    ..kak.......
    ..kk........
""")]
SPRITES["icon_blades"] = [SPRITES["blade"][0]]
SPRITES["icon_aura"] = [text("""
    ....kkkk....
    ...kSkkSk...
    ..kkkkkkkk..
    ..kSTTTTSk..
    ..kGGMGGgk..
    ..kGMcMGgk..
    ..kGMccMgk..
    ..kGMcMGgk..
    ..kgGMGggk..
    ..kSSTTSsk..
    ..kkkkkkkk..
    ............
""")]
SPRITES["icon_nova"] = [text("""
    .....kk.....
    .kk.kook.kk.
    .kakkookkak.
    ..kaayyaak..
    .kkayccyakk.
    kooycccyyook
    kooyccccyook
    .kkayccyakk.
    ..kaayyaak..
    .kakkookkak.
    .kk.kook.kk.
    .....kk.....
""")]
SPRITES["icon_might"] = [text("""
    .........kkk
    ........kcTk
    .......kcTSk
    ......kcTSk.
    .....kcTSk..
    .kk.kcTSk...
    .kakcTSk....
    ..kaaSk.....
    ..kHaak.....
    .kHkkaak....
    kHk..kkk....
    kk..........
""")]
SPRITES["icon_haste"] = [text("""
    .kkkkkkkkkk.
    .kaayyyyaak.
    ..kkkkkkkk..
    ..kiqqqqBk..
    ..kiyyyyBk..
    ...kiyyBk...
    ....kyBk....
    ...kiyqBk...
    ..kiqyqqBk..
    ..kiyyyyBk..
    .kaayyyyaak.
    .kkkkkkkkkk.
""")]
SPRITES["icon_boots"] = [text("""
    ...kkkkkk...
    ...kttHHk...
    ...ktHHhk...
    ...ktHHhk...
    .kkktHHhk...
    kccktHHhkk..
    kTcckHHHHHk.
    .kTTktHHHHHk
    ..kkktHHHHhk
    ...khhhhhhhk
    ...kkkkkkkkk
    ............
""")]
SPRITES["boomerang"] = turns(text("""
    .kkkkkkk....
    kyyyyyyak...
    kyccyaaaak..
    .kkkkkyaaok.
    ......kyaok.
    ......kyaok.
    ......kyaok.
    ......kyaok.
    ......kyaok.
    ......kaook.
    .......kkk..
    ............
"""))
SPRITES["icon_boomerang"] = [SPRITES["boomerang"][0]]
SPRITES["flare"] = [text("""
    ..kk....
    .kyyk...
    kycak...
    kyarrk..
    .kkrrrk.
    ...krrwk
    ....kwwk
    .....kk.
""")]
SPRITES["blast"] = [ring(26, 6, 9, "c"), ring(26, 10, 7, lambda x, y: "c" if (x * y) % 5 else "y"), ring(26, 12.6, 4.5, lambda x, y: "a" if (x + y * 2) % 7 else "y"), ring(26, 13, 2, lambda x, y: "o" if (x * 3 + y) % 5 < 2 else ".")]
SPRITES["icon_flare"] = [text("""
    .....y......
    ..y.kkk.y...
    ...kcyak....
    ..kcyyaak...
    ..kyyaaok...
    ...kaaok....
    ...kkkkkk...
    ....krrrwk..
    .....krrrwk.
    ......krrwk.
    .......kwwk.
    ........kk..
""")]
SPRITES["icon_wick"] = [text("""
    .....kk.....
    ....kyak....
    ...kycyak...
    ...kyccak...
    ...kayyak...
    ....kkkk....
    ...kcTTSk...
    ...kccTSk...
    ...kcTTSk...
    ..kkcccSkk..
    .kaayyyaaok.
    ..kkkkkkkk..
""")]
SPRITES["icon_bell"] = [text("""
    .....kk.....
    ....kyyk....
    ....kkkk....
    ...kycaak...
    ..kycyaaok..
    ..kycyaaok..
    ..kycyaaok..
    .kycyyaaaok.
    .kyyyyaaook.
    kkkkkkkkkkkk
    ....khhk....
    .....kk.....
""")]
SPRITES["icon_buckle"] = [text("""
    ............
    .kkkkkkkkkk.
    .kcTTTTTTSk.
    .kTSkkkkSSk.
    kkTkhHHhkSkk
    HkTkTTTTTTkH
    HkTkSSSSSSkH
    kkTkhHHhkSkk
    .kTSkkkkSSk.
    .kTSSSSSSsk.
    .kkkkkkkkkk.
    ............
""")]
SPRITES["icon_heart"] = SPRITES["heart"]
SPRITES["icon_magnet"] = SPRITES["magnet"]
SPRITES["coin"] = [text("""
    ..kkkk..
    .kyccak.
    kycyaaok
    kcyakaok
    kyyakaok
    kyaaaaok
    .kaaook.
    ..kkkk..
""")]

# --- Ground. Pixels are steps on a ramp, 0 dark to 4 light, 5 and 6 accents, 7 ink. The game recolours them through the night. ---

GROUND = {
    "leaves": ["..5...4.", ".55.4.44", "..5..4..", "4..5....", "44...55."],
    "leaves2": [".4..5..", "44.55.4", ".4..5..", "...4..."],
    "crate": [".777777777.", "74444444447", "73373337337", "74444444447", "73373337337", "72222222227", ".111111111."],
    "ladder": ["7..........7", "777777777777", "7..........7", "7..........7", "777777777777", "7..........7", "1..........1"],
    "sapling": ["..444..", ".45544.", "4454443", ".34433.", "...7...", "...7...", "..111.."],
    "tuft": ["3..4.3.", ".3.4.3.", ".33433.", "..333.."],
    "tuft2": ["..4...", "3.4.3.", ".3433."],
    "flower": [".5...", "565..", ".5.5.", ".3565", ".3.5.", "..33."],
    "flower2": ["..6..", ".656.", "..6..", "..3..", ".33.."],
    "shroom": ["..555..", ".56555.", "5555565", "..444..", "..343.."],
    "stone": ["..3344..", ".334444.", "23333443", "12233331", ".111111."],
    "pebble": [".34.", "2334", ".11."],
    "grave": ["..7777777..", ".733344437.", "73333344437", "73337333437", "73377733437", "73337333337", "73337333327", "72333333327", "72233333227", "11111111111"],
    "cross": ["...777....", "...7347...", "7777347777", "7334334437", "7777337777", "...7337...", "...7327...", "...7327...", "..111111.."],
    "stump": ["..777777..", ".74455447.", "7445544547", "7344444437", "7233233327", "7223233227", "1111111111"],
    "bone": ["4....4.", "44334.4", ".4334..", "4.4..4."],
    "slab": [".33333333.", "3444433333", "3333333332", "3333323332", ".22222222."],
    "reeds": ["4...5...", "4.4.5.4.", "3.4.3.4.", "3.3434..", ".33433..", ".23332.."],
    "lily": ["..33333...", ".3444433..", "344443.33.", "3444433333", ".33333333.", "..22222..."],
    "lilyflower": ["...6.6....", "..65556...", ".3666633..", "3444433333", ".33333333.", "..22222..."],
    "puddle": ["....000000....", "..0000000000..", ".000440000000.", "00000000004400", ".000000000000.", "...00000000..."],
    "log": [".777777777777.", "74555444444437", "75666544444437", "75655533333327", "74555333322227", ".777777777777."],
    "post": [".777.", "74437", "73337", "73327", "73327", "73227", "11111"],
    "fence": [".7......7..", "747....747.", "7377777737.", "7344444437.", "7377777737.", "737....737.", "727....727.", "111....111."],
}


def tile(n=256):
    """Base grass: three close shades in soft patches that wrap, with sparse blades. Low contrast on purpose."""
    seed = [1]

    def rnd():
        seed[0] = seed[0] * 1103515245 + 12345 & 0x7fffffff
        return seed[0] / 0x7fffffff

    def field(cells):
        v = [[rnd() for _ in range(cells)] for _ in range(cells)]

        def at(x, y):
            fx, fy = x * cells / n, y * cells / n
            x0, y0 = int(fx), int(fy)
            tx, ty = fx - x0, fy - y0
            tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
            p = lambda i, j: v[(y0 + j) % cells][(x0 + i) % cells]
            return (p(0, 0) * (1 - tx) + p(1, 0) * tx) * (1 - ty) + (p(0, 1) * (1 - tx) + p(1, 1) * tx) * ty
        return at
    big, small = field(8), field(32)
    px = {}
    for y in range(n):
        for x in range(n):
            q = big(x // 2 * 2, y // 2 * 2) * .72 + small(x // 2 * 2, y // 2 * 2) * .28
            px[x, y] = 1 if q < .39 else 3 if q > .64 else 2
    for _ in range(260):
        x, y = int(rnd() * n), int(rnd() * n)
        c = min(3, px[x, y] + 1) if rnd() < .7 else max(1, px[x, y] - 1)
        for a, b in ((0, 0), (0, 1), (2, 1), (1, 2)) if rnd() < .6 else ((0, 0), (1, 0)):
            px[(x + a) % n, (y + b) % n] = c
    return px


# --- Lettering: our own 5 by 6 capitals, used for every word in the game. ---

FONT = dict(zip("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,:!?+-%/'()*", """
.###. #...# #...# ##### #...# #...#|####. #...# ####. #...# #...# ####.|.#### #.... #.... #.... #.... .####|####. #...# #...# #...# #...# ####.
##### #.... ####. #.... #.... #####|##### #.... ####. #.... #.... #....|.#### #.... #..## #...# #...# .####|#...# #...# ##### #...# #...# #...#
### .#. .#. .#. .#. ###|..### ...#. ...#. ...#. #..#. .##..|#...# #..#. ###.. #..#. #...# #...#|#.... #.... #.... #.... #.... #####
#...# ##.## #.#.# #...# #...# #...#|#...# ##..# #.#.# #..## #...# #...#|.###. #...# #...# #...# #...# .###.|####. #...# #...# ####. #.... #....
.###. #...# #...# #.#.# #..#. .##.#|####. #...# #...# ####. #..#. #...#|.#### #.... .###. ....# ....# ####.|##### ..#.. ..#.. ..#.. ..#.. ..#..
#...# #...# #...# #...# #...# .###.|#...# #...# #...# #...# .#.#. ..#..|#...# #...# #...# #.#.# ##.## #...#|#...# .#.#. ..#.. ..#.. .#.#. #...#
#...# #...# .#.#. ..#.. ..#.. ..#..|##### ...#. ..#.. .#... #.... #####|.###. ##.## #...# #...# ##.## .###.|..#.. .##.. ..#.. ..#.. ..#.. .###.
.###. #...# ...#. ..#.. .#... #####|####. ....# .###. ....# ....# ####.|#..#. #..#. #..#. ##### ...#. ...#.|##### #.... ####. ....# ....# ####.
.###. #.... ####. #...# #...# .###.|##### ....# ...#. ..#.. ..#.. ..#..|.###. #...# .###. #...# #...# .###.|.###. #...# #...# .#### ....# .###.
. . . . . #|.. .. .. .. .# #.|. # . . # .|# # # # . #|###. ...# .##. .#.. .... .#..|... ... .#. ### .#. ...|... ... ... ### ... ...
##..# ##.#. ..#.. ..#.. .#.## #..##|...# ..#. ..#. .#.. .#.. #...|# # . . . .|.# #. #. #. #. .#|#. .# .# .# .# #.|... #.# .#. #.# ... ...
""".replace("\n", "|").strip("|").split("|")))
FONT = {c: g.split(" ") for c, g in FONT.items()}
assert all(len(g) == 6 and len({len(r) for r in g}) == 1 for g in FONT.values()), [c for c, g in FONT.items() if len(g) != 6]


def write(g, msg, x, y, c):
    for ch in msg.upper():
        if ch in FONT:
            g.stamp([r.replace("#", c) for r in FONT[ch]], x, y)
            x += len(FONT[ch][0])
        else:
            x += 2
        x += 1
    return x


# --- Wordmark: DUSK as four blocks with the sunset falling through them. ---

def wordmark():
    g = Grid(92, 30)
    bands = "ccyyyaaaaoooorrrrrwwwwvvvv"
    letters = [
        [[(0, 0), (12, 0), (19, 7), (19, 17), (12, 24), (0, 24)], [(7, 6), (10, 6), (13, 9), (13, 15), (10, 18), (7, 18)]],
        [[(0, 0), (7, 0), (7, 16), (9, 18), (11, 18), (13, 16), (13, 0), (20, 0), (20, 18), (14, 24), (6, 24), (0, 18)]],
        [[(6, 0), (19, 0), (19, 6), (8, 6), (7, 7), (7, 8), (8, 9), (14, 9), (20, 14), (20, 19), (15, 24), (0, 24), (0, 18), (12, 18), (13, 17), (13, 16), (12, 15), (5, 15), (0, 10), (0, 5)]],
        [[(0, 0), (7, 0), (7, 8), (13, 0), (21, 0), (12.5, 11.5), (21, 24), (13, 24), (7, 15.5), (7, 24), (0, 24)]],
    ]
    x = 2
    for solid, *holes in letters:
        shape = Grid(92, 30)
        move = lambda pts: [(a + x, b + 2) for a, b in pts]
        shape.poly(move(solid), lambda _, yy: bands[yy - 2])
        for h in holes:
            shape.poly(move(h), ".")
        g.px.update(shape.px)
        x += 22
    face = dict(g.px)
    for (a, b) in face:  # a solid drop, one block deep
        for d in (1, 2):
            if (a, b + d) not in face:
                g.set(a, b + d, "k")
    g.outline()
    return g


# --- Key art: the field at sundown. Same 3x pixel as the game. ---

def sky(g, horizon, cx, r, bands, sun="ccyyyy"):
    """Flat sky bands that bow around the sun."""
    for y in range(g.h):
        for x in range(g.w):
            d = math.hypot((x + .5 - cx) * .8, (y + .5 - horizon) * 1.25)
            g.set(x, y, bands[min(len(bands) - 1, int(max(0, d - r) / (g.h * 1.25 / len(bands))))])
    for y in range(horizon + 1):
        for x in range(g.w):
            if math.hypot(x + .5 - cx, y + .5 - horizon + r * .25) <= r:
                k = (y - (horizon - r * 1.25)) / (r * 1.25)
                cut = k > .5 and int((k - .5) * r * .55) % 3 == 2
                if not cut:
                    g.set(x, y, sun[min(len(sun) - 1, int(k * len(sun)))])


def hill(g, base, amp, freq, phase, c, lip=None):
    for x in range(g.w):
        top = int(base - amp * (math.sin(x * freq + phase) + .45 * math.sin(x * freq * 2.7 + phase * 2)))
        for y in range(max(0, top), g.h):
            g.set(x, y, lip if lip and y == top else c)


def tree(g, x, y, h, c):
    """A bare tree, drawn as thick straight limbs."""
    def limb(x, y, ang, length, w):
        for i in range(int(length)):
            for a in range(max(1, int(w))):
                g.set(int(x + a - w / 2), int(y), c)
            x += math.cos(ang)
            y += math.sin(ang)
        if length > 5:
            limb(x, y, ang - .55, length * .62, w * .6)
            limb(x, y, ang + .65, length * .55, w * .6)
    limb(x, y, -math.pi / 2, h * .42, h * .09 + 1)


def flat(g, c):
    n = Grid(g.w, g.h)
    n.px = {p: c for p in g.px}
    return n


def field(w=520, h=300, bats=True):
    g = Grid(w, h)
    horizon = int(h * .64)
    sky(g, horizon, w // 2, 62, "aoorrwwvvnnnk")
    r = 7
    for _ in range(70):  # stars, only in the dark bands
        r = r * 16807 % 2147483647
        x, y = r % w, r // w % int(h * .5)
        if g.px[x, y] in "nk":
            g.set(x, y, "l" if r % 3 else "c")
    hill(g, horizon + 2, 7, .021, 1.0, "w", "r")
    # the Warden's keep, far off
    kx = int(w * .79)
    for a, b, hh in ((-15, 6, 26), (-7, 14, 18), (9, 7, 34), (3, 5, 22)):
        g.poly([(kx + a, horizon - hh), (kx + a + b, horizon - hh), (kx + a + b, horizon + 8), (kx + a, horizon + 8)], "w")
        for i in range(0, b, 3):
            g.set(kx + a + i, horizon - hh - 1, "w")
    g.poly([(kx + 8, horizon - 34), (kx + 12.5, horizon - 46), (kx + 17, horizon - 34)], "w")
    g.set(kx + 12, horizon - 26, "y")
    g.set(kx + 12, horizon - 25, "a")
    hill(g, horizon + 20, 8, .016, 3.4, "v")
    hill(g, horizon + 38, 6, .013, .4, "n")
    for x, tall in ((.17, 88), (.27, 52), (.90, 70)):
        x = int(w * x)
        tree(g, x, next(y for y in range(horizon + 22, h) if g.px[x, y] == "n") + 3, tall, "n")
    ink = {"7": "k", "5": "v", "3": "n", "4": "v", "2": "n", "1": "k"}
    for name, x, dy in (("grave", .30, 27), ("cross", .36, 26), ("grave", .66, 27), ("fence", .71, 28), ("fence", .731, 28), ("cross", .10, 27), ("stump", .80, 30)):
        y = next(y for y in range(horizon + 22, h) if g.px[int(w * x), y] == "n")
        rows = GROUND[name]
        g.stamp(["".join(ink.get(c, c) for c in r) for r in rows], int(w * x), y - len(rows) + 3)
    hill(g, horizon + 62, 5, .024, 2.0, "k")
    for x in range(0, w, 3):  # grass along the near edge
        y = next((y for y in range(horizon + 40, h) if g.px[x, y] == "k"), None)
        if y:
            for i in range((x * 7919) % 5):
                g.set(x + (i > 2), y - i, "k")
    for name, x, y in ((0, .13, .2), (1, .21, .33), (2, .77, .17), (0, .84, .31)) if bats else ():
        g.stamp(["".join(flat(SPRITES["bat"][name], "k").px.get((a, b), ".") for a in range(16)) for b in range(10)], int(w * x), int(h * y))
    return g


def marsh(w=520, h=300):
    """The Marsh at last light: a low moon, black water, reeds and a far lamp."""
    g = Grid(w, h)
    horizon = int(h * .6)
    sky(g, horizon - 2, int(w * .5), 46, "qBbbmmmvvnnnn", "iicccc")
    r = 11
    for _ in range(80):
        r = r * 16807 % 2147483647
        x, y = r % w, r // w % int(h * .5)
        if g.px[x, y] in "nv":
            g.set(x, y, "l" if r % 3 else "i")
    hill(g, horizon - 6, 7, .019, .6, "m", "g")
    for i, x in enumerate((30, 52, 88, 372, 402, 431, 476)):  # a line of dead firs
        top = next(y for y in range(h) if g.px[x, y] == "g")
        tall = 26 + (i * 13) % 22
        for y in range(tall):
            half = int(y * .22 + (y % 5) * .7)
            for a in range(-half, half + 1):
                g.set(x + a, top - tall + y + 2, "m")
    for y in range(horizon, h):  # water: the sky again, broken into strips
        for x in range(w):
            wave = math.sin(y * .9 + math.sin(x * .05 + y) * 1.4)
            src = g.px.get((x + int(wave * 2), max(0, 2 * horizon - y - (y - horizon) // 2)), "n")
            dark = {"q": "B", "B": "b", "i": "q", "c": "q", "b": "m", "m": "n", "g": "m", "v": "n", "n": "k", "l": "n"}
            g.set(x, y, dark.get(src, "k") if (y * 7 + x // 23) % 9 else src if src in "qi" else dark.get(src, "k"))
    boat = SPRITES["ferryman"][0]
    small = Grid(boat.w, boat.h)
    small.px = {p: "k" if c not in "qci" else "c" if c in "ci" else "q" for p, c in boat.px.items()}
    put(g, small, int(w * .80), horizon + 34)
    hill(g, h - 34, 5, .02, 1.7, "k", "m")
    for i in range(46):  # reeds along the near bank
        x = (i * 83 + 17) % w
        base = next(y for y in range(h - 60, h) if g.px[x, y] in "mk" and g.px.get((x, y + 1)) == "k")
        tall = 14 + (i * 29) % 26
        for y in range(tall):
            g.set(x + int((y / tall) ** 2 * ((i % 5) - 2) * 2), base - y, "k")
        if i % 3 == 0:
            for y in range(6):
                for a in (0, 1):
                    g.set(x + int(((i % 5) - 2) * 2) + a, base - tall - y + 2, "h" if y else "k")
    return g


def orchard(w=520, h=300):
    """The Orchard under a harvest moon: rows of round trees, a ladder, and one tree that is looking at you."""
    g = Grid(w, h)
    horizon = int(h * .62)
    sky(g, horizon - 4, w // 2, 54, "orwwvvvnnnnk", "aayyyc")
    r = 5
    for _ in range(70):
        r = r * 16807 % 2147483647
        x, y = r % w, r // w % int(h * .5)
        if g.px[x, y] in "nk":
            g.set(x, y, "l" if r % 3 else "c")
    hill(g, horizon - 4, 6, .017, 2.2, "w", "r")

    def fruit_tree(x, y, k, leaf, trunk, fruit):
        g.poly([(x - 2 * k, y), (x + 2 * k, y), (x + 1.4 * k, y - 12 * k), (x - 1.4 * k, y - 12 * k)], trunk)
        for dx, dy, a, b in ((-6, -15, 7, 5.5), (6, -15, 7, 5.5), (0, -19, 9, 6.5)):
            g.blob(x + dx * k, y + dy * k, a * k, b * k, leaf)
        for i in range(int(7 * k)):
            a, b = x + int(((i * 37) % 21 - 10) * k), y - int((12 + (i * 23) % 11) * k)
            if g.px.get((a, b)) in tuple(leaf):
                g.set(a, b, fruit), g.set(a + 1, b, fruit), g.set(a, b + 1, fruit), g.set(a + 1, b + 1, fruit)

    for row, (base, k, leaf, trunk, fruit, gap) in enumerate(((horizon + 10, .9, "vv", "v", "w", 34), (horizon + 32, 1.5, "nnv", "n", "r", 62), (horizon + 66, 2.5, "kkn", "k", "o", 112))):
        hill(g, base - 4, 3, .012, row * 1.3, "vnk"[row])
        for i in range(-1, w // gap + 2):
            x = i * gap + (gap // 2 if row % 2 else 0)
            if row < 2 or abs(x - w // 2) > 90:
                fruit_tree(x, base + (i % 2) * 2, k, leaf, trunk, fruit)
    boss = SPRITES["oldtree"][0]  # far off, a shape with its eyes lit
    dark = Grid(boss.w, boss.h)
    dark.px = {p: "k" if c not in "co" or p[1] < 28 else c for p, c in boss.px.items()}
    put(g, dark, w // 2 + 74, horizon + 44)
    for y in range(horizon + 8, h - 26):  # a ladder against the near tree
        for x in (int(w * .245), int(w * .245) + 10):
            g.set(x + (h - y) // 7, y, "k")
        if y % 6 == 0:
            for a in range(11):
                g.set(int(w * .245) + a + (h - y) // 7, y, "k")
    hill(g, h - 30, 4, .021, .7, "k")
    return g


# --- Icon: one face against one sun. 64 by 64. ---

def icon():
    g = Grid(64, 64)
    sky(g, 46, 32, 29, "orrwwvvnnn", "ccyyyy")
    for x, y in ((6, 6), (14, 13), (55, 5), (59, 17), (47, 9), (4, 22)):
        g.set(x, y, "c")
    hill(g, 53, 2, .11, 2.2, "v", "V")
    g2 = Grid(64, 64)
    # body
    g2.poly([(14, 64), (17, 54), (25, 49), (39, 49), (47, 54), (50, 64)], lambda x, y: "B" if x + y < 78 and x < 27 else "b")
    # face
    g2.poly([(19, 33), (45, 33), (45, 47), (41, 53), (23, 53), (19, 47)], lambda x, y: "t" if x > 41 or y < 36 else "p")
    # beard
    g2.poly([(19, 45), (24, 48), (40, 48), (45, 45), (44, 54), (38, 61), (32, 63), (26, 61), (20, 54)], lambda x, y: "T" if x > 40 or x + y > 94 else "c")
    for x in (26, 37):  # eyes
        g2.poly([(x, 38), (x + 4, 38), (x + 4, 46), (x, 46)], "k")
        g2.poly([(x + 2, 39), (x + 4, 39), (x + 4, 41), (x + 2, 41)], "c")
    # hat
    g2.poly([(20, 30), (24, 18), (30, 9), (38, 5), (47, 6), (52, 11), (52, 16), (47, 13), (42, 14), (41, 19), (44, 30)],
            lambda x, y: "q" if x < 27 + (18 - y) * .55 and y < 27 and x - (30 - y) * .5 < 22 else "B" if x < 37 else "b")
    g2.poly([(19, 25), (43, 25), (45, 31), (18, 31)], lambda x, y: "y" if x < 27 else "a" if x < 39 else "o")
    g2.poly([(29, 24), (36, 24), (36, 32), (29, 32)], "k")
    g2.poly([(31, 26), (34, 26), (34, 30), (31, 30)], "c")
    g2.poly([(7, 33), (12, 30), (52, 30), (57, 33), (57, 36), (50, 38), (14, 38), (7, 36)], lambda x, y: "q" if y < 32 and x < 30 or y < 31 and x < 38 else "B" if y < 35 - (x > 46) else "b")
    g2.outline()
    g.px.update({p: c for p, c in g2.px.items()})
    return g


# --- Sheets ---

def png(path, w, h, at, scale=1):
    raw = bytearray()
    for y in range(h):
        row = b"".join(bytes(at(x, y)) * scale for x in range(w))
        raw += (b"\0" + row) * scale

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w * scale, h * scale, 8, 6, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def pack(sprites, width=256):
    """Shelf packing, a clear pixel between neighbours."""
    todo = sorted(((n, i, g) for n, fs in sprites.items() for i, g in enumerate(fs)), key=lambda s: (-s[2].h, s[0], s[1]))
    x = y = tall = 0
    where, px = {}, {}
    for n, i, g in todo:
        if x + g.w > width:
            x, y, tall = 0, y + tall + 1, 0
        where.setdefault(n, {})[i] = (x, y, g.w, g.h)
        px.update({(x + a, y + b): c for (a, b), c in g.px.items()})
        x, tall = x + g.w + 1, max(tall, g.h)
    return where, px, y + tall + 1


def look(g, clear=(0, 0, 0, 0)):
    return lambda x, y: (*RGB[g.px[x, y]], 255) if (x, y) in g.px else clear


def svg(g, size, body, clip):
    """Runs of pixels as rects, so the icon stays sharp at any size."""
    cell = body / g.w
    off = (size - body) / 2
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}" shape-rendering="crispEdges">',
           f'<clipPath id="c"><rect x="{off}" y="{off}" width="{body}" height="{body}" rx="{clip}"/></clipPath><g clip-path="url(#c)">']
    for y in range(g.h):
        x = 0
        while x < g.w:
            c, n = g.px.get((x, y)), 1
            while x + n < g.w and g.px.get((x + n, y)) == c:
                n += 1
            if c:
                out.append(f'<path fill="#{PAL[c]}" d="M{off + x * cell:g} {off + y * cell:g}h{n * cell:g}v{cell:g}h-{n * cell:g}z"/>')
            x += n
    return "\n".join(out + ["</g></svg>", ""])


def icon_png(path, g, size=1024, body=832, clip=186):
    """The icon with its rounded corners cut and smoothed."""
    cell, off = body // g.w, (size - body) // 2

    def at(x, y):
        bx, by = x - off, y - off
        if not (0 <= bx < body and 0 <= by < body):
            return (0, 0, 0, 0)
        dx = max(clip - bx - .5, bx + .5 - body + clip, 0)
        dy = max(clip - by - .5, by + .5 - body + clip, 0)
        edge = clip - math.hypot(dx, dy) + .5
        return (*RGB[g.px[bx // cell, by // cell]], int(255 * min(1, max(0, edge))))
    png(path, size, size, at)


def put(g, src, x, y):
    """Places a sprite by its centre bottom."""
    for (a, b), c in src.px.items():
        g.set(x - src.w // 2 + a, y - src.h + b, c)


def label(g, msg, x, y, c="c"):
    w = sum((len(FONT[ch][0]) if ch in FONT else 2) + 1 for ch in msg.upper()) - 1
    write(g, msg, x - w // 2, y, c)


def brand(d):
    d.mkdir(parents=True, exist_ok=True)
    icon_png(d / "icon-1024.png", icon())
    word = wordmark()
    png(d / "wordmark.png", word.w, word.h, look(word), 12)

    card = field(427, 214, bats=False)
    big = Grid(word.w * 2, word.h * 2)
    big.px = {(x * 2 + a, y * 2 + b): c for (x, y), c in word.px.items() for a in (0, 1) for b in (0, 1)}
    put(card, big, 213, 74)
    for n, f, x in (("bones", 0, 78), ("ghoul", 1, 104), ("brute", 0, 136), ("witch", 1, 182), ("mage", 0, 213), ("knight", 2, 244), ("brute", 1, 292), ("ghoul", 0, 322), ("bones", 1, 347)):
        put(card, SPRITES[n][f], x, 204)
    png(d / "social.png", card.w, card.h, look(card), 3)

    cast = Grid(320, 152)
    cast.poly([(0, 0), (320, 0), (320, 152), (0, 152)], "n")
    for i, n in enumerate(("mage", "knight", "witch")):
        put(cast, SPRITES[n][0], 40 + i * 48, 44)
        label(cast, n, 40 + i * 48, 50)
    for i, n in enumerate(("bat", "ghoul", "bones", "brute")):
        put(cast, SPRITES[n][0], 30 + i * 36, 118)
        label(cast, n, 30 + i * 36, 126, "T")
    put(cast, SPRITES["elite"][0], 200, 118)
    label(cast, "Lantern Jack", 200, 126, "a")
    put(cast, SPRITES["warden"][0], 276, 118)
    label(cast, "The Warden", 276, 126, "l")
    for i, n in enumerate(("gem", "gem_big", "gem_huge", "heart", "magnet", "bomb", "chest", "coin")):
        put(cast, SPRITES[n][0], 176 + i * 18, 44)
    png(d / "cast.png", cast.w, cast.h, look(cast), 4)

    ramps = ["knvVl", "wroay", "c", "mgGM", "bBqi", "hHtp", "sST"]
    names = ["Night", "Sundown", "Lamp", "Moss", "Water", "Skin", "Bone"]
    pal = Grid(250, 12 + 26 * len(ramps))
    pal.poly([(0, 0), (pal.w, 0), (pal.w, pal.h), (0, pal.h)], "k")
    for r, ramp in enumerate(ramps):
        y = 10 + r * 26
        write(pal, names[r], 8, y + 6, "c")
        for i, c in enumerate(ramp):
            x = 54 + i * 39
            pal.poly([(x - 1, y - 1), (x + 37, y - 1), (x + 37, y + 11), (x - 1, y + 11)], "v")
            pal.poly([(x, y), (x + 36, y), (x + 36, y + 10), (x, y + 10)], c)
            write(pal, PAL[c], x, y + 13, "T")
    png(d / "palette.png", pal.w, pal.h, look(pal), 4)


# --- Steam store art. Exact sizes from Valve, art and title only. ---

def fit(path, g, w, h, scale):
    """Writes the grid at `scale`, cropped to exactly w x h, trimming evenly from every side."""
    ox, oy = (g.w * scale - w) // 2, (g.h * scale - h) // 2
    assert ox >= 0 and oy >= 0, (path, ox, oy)
    see = look(g)
    rows = [b"".join(bytes(see(x, y)) * scale for x in range(g.w))[ox * 4:(ox + w) * 4] for y in range(g.h)]
    chunk = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    raw = b"".join(b"\0" + rows[(y + oy) // scale] for y in range(h))
    Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


# Dusk is taken on Steam, so the game is called Lantern Jack there. Same blocks, same sunset, 18 wide.
STEAM_LETTERS = {
    "L": [[(0, 0), (7, 0), (7, 18), (17, 18), (17, 24), (0, 24)]],
    "A": [[(4, 0), (14, 0), (18, 5), (18, 24), (11, 24), (11, 17), (7, 17), (7, 24), (0, 24), (0, 5)], [(7, 6), (11, 6), (11, 11), (7, 11)]],
    "N": [[(0, 0), (6, 0), (11, 9), (11, 0), (18, 0), (18, 24), (12, 24), (7, 15), (7, 24), (0, 24)]],
    "T": [[(0, 0), (18, 0), (18, 6), (12.5, 6), (12.5, 24), (5.5, 24), (5.5, 6), (0, 6)]],
    "E": [[(0, 0), (17, 0), (17, 6), (7, 6), (7, 9), (14, 9), (14, 15), (7, 15), (7, 18), (17, 18), (17, 24), (0, 24)]],
    "R": [[(0, 0), (13, 0), (18, 5), (18, 11), (14.5, 14.5), (18, 24), (11, 24), (8, 16), (7, 16), (7, 24), (0, 24)], [(7, 6), (10, 6), (11, 7), (11, 9), (10, 10), (7, 10)]],
    "J": [[(6, 0), (18, 0), (18, 19), (13, 24), (5, 24), (0, 19), (0, 15), (7, 15), (7, 17), (8, 18), (10, 18), (11, 17), (11, 6), (6, 6)]],
    "C": [[(5, 0), (13, 0), (18, 5), (18, 9), (11, 9), (11, 7), (10, 6), (8, 6), (7, 7), (7, 17), (8, 18), (10, 18), (11, 17), (11, 15), (18, 15), (18, 19), (13, 24), (5, 24), (0, 19), (0, 5)]],
    "K": [[(0, 0), (7, 0), (7, 8), (11, 0), (18, 0), (12, 11.5), (18, 24), (11, 24), (7, 16), (7, 24), (0, 24)]],
}


def steam_word(lines=("LANTERN", "JACK")):
    bands, wide, high = "ccyyyaaaaoooorrrrrwwwwvvvv", max(map(len, lines)) * 20 + 2, 29 * len(lines) + 1
    face = {}
    for n, line in enumerate(lines):
        x, y = (wide - len(line) * 20 + 2) // 2, 2 + n * 29
        for ch in line:
            if ch == " ":
                x += 20
                continue
            shape = Grid(wide, high)
            solid, *holes = STEAM_LETTERS[ch]
            shape.poly([(a + x, b + y) for a, b in solid], lambda _, yy, y=y: bands[yy - y])
            for h in holes:
                shape.poly([(a + x, b + y) for a, b in h], ".")
            face.update(shape.px)
            x += 20
    g = Grid(wide, high)
    g.px = dict(face)
    for (a, b) in face:
        for d in (1, 2):
            if (a, b + d) not in face:
                g.set(a, b + d, "k")
    g.outline()
    return g


def grow(src, k):
    g = Grid(src.w * k, src.h * k)
    g.px = {(x * k + a, y * k + b): c for (x, y), c in src.px.items() for a in range(k) for b in range(k)}
    return g


def capsule(path, w, h, scale, title, top, cast=(), step=30, feet=8, tall=0):
    g = field(-(-w // scale), tall or -(-h // scale), bats=False)  # `tall`: a slice from the middle of a taller scene
    if title:
        big = grow(steam_word(), title)
        put(g, big, g.w // 2, top + big.h)
    for i, (n, f, size) in enumerate(cast):
        put(g, grow(SPRITES[n][f], size), round(g.w / 2 + (i - (len(cast) - 1) / 2) * step), g.h - feet)
    fit(path, g, w, h, scale)


def steam(d):
    d.mkdir(parents=True, exist_ok=True)
    team = (("witch", 1, 2), ("mage", 0, 2), ("elite", 0, 2), ("knight", 2, 2), ("ranger", 0, 2))
    capsule(d / "header_920x430.png", 920, 430, 2, 2, 4, team, 74, 6)
    capsule(d / "small_462x174.png", 462, 174, 2, 1, 46, tall=150)
    capsule(d / "main_1232x706.png", 1232, 706, 3, 2, 8, team, 70, 8)
    capsule(d / "vertical_748x896.png", 748, 896, 2, 2, 40, (("witch", 1, 2), ("mage", 0, 2), ("elite", 0, 4), ("knight", 2, 2), ("ranger", 0, 2)), 76, 20)
    capsule(d / "library_600x900.png", 600, 900, 2, 2, 40, (("witch", 1, 2), ("elite", 0, 4), ("knight", 2, 2)), 100, 24)
    capsule(d / "hero_3840x1240.png", 3840, 1240, 6, 0, 0, (("ghoul", 1, 1), ("brute", 0, 1)) + team + (("brute", 1, 1), ("ghoul", 0, 1)), 66, 14)
    word = steam_word()
    clear = Grid(160, 64)
    put(clear, word, 80, 62)
    fit(d / "logo_1280x512.png", clear, 1280, 512, 8)
    face = icon()  # square and full, Steam cuts its own corners
    fit(d / "shortcut_256x256.png", face, 256, 256, 4)
    fit(d / "app_184x184.png", face, 184, 184, 3)


def main():
    where, px, h = pack(SPRITES)
    # The bottom half is the same sheet in one flat colour, for the hit flash.
    white = (255, 250, 236, 255)
    png(ROOT / "art/sprites.png", 256, h * 2,
        lambda x, y: ((*RGB[px[x, y]], 255) if (x, y) in px else white if (x, y - h) in px else (0, 0, 0, 0)))

    # Ground art holds ramp steps, not colours: red = step * 32.
    step = lambda c: (int(c) * 32, 0, 0, 255)
    base = tile()
    png(ROOT / "art/ground.png", 256, 256, lambda x, y: step(base[x, y]))
    gw, gp, gh = pack({n: [text("\n".join(r))] for n, r in GROUND.items()}, 128)
    png(ROOT / "art/props.png", 128, gh, lambda x, y: step(gp[x, y]) if (x, y) in gp else (0, 0, 0, 0))

    letters, fx, fpx = {}, 0, set()
    for c, rows in FONT.items():
        letters[c] = (fx, len(rows[0]))
        fpx |= {(fx + x, y) for y, r in enumerate(rows) for x, v in enumerate(r) if v == "#"}
        fx += len(rows[0]) + 1
    png(ROOT / "art/font.png", fx, 6, lambda x, y: (255, 255, 255, 255 if (x, y) in fpx else 0))

    word, art, ico = wordmark(), field(), icon()
    png(ROOT / "art/wordmark.png", word.w, word.h, look(word))
    long = steam_word(("LANTERN JACK",))
    png(ROOT / "art/wordmark_steam.png", long.w, long.h, look(long))
    png(ROOT / "art/title.png", art.w, art.h, look(art))
    wet = marsh()
    png(ROOT / "art/title_marsh.png", wet.w, wet.h, look(wet))
    late = orchard()
    png(ROOT / "art/title_orchard.png", late.w, late.h, look(late))
    (ROOT / "icon.svg").write_text(svg(ico, 1024, 832, 186))

    out = ["class_name Atlas", "## Written by tools/art.py. Do not edit.", "", f"const FLASH := {h}", "const SPRITES := {"]
    for n in sorted(where):
        out.append(f'\t"{n}": [' + ", ".join("Rect2(%d, %d, %d, %d)" % where[n][i] for i in sorted(where[n])) + "],")
    out += ["}", "const PROPS := {"]
    out += [f'\t"{n}": Rect2(%d, %d, %d, %d),' % gw[n][0] for n in sorted(gw)]
    out += ["}", "const FONT := {"]
    out += ['\t"%s": Vector2i(%d, %d),' % (c, *v) for c, v in letters.items()]
    out += ["}", "const PAL := {"]
    out += [f'\t"{k}": Color("{v}"),' for k, v in PAL.items()]
    (ROOT / "scripts/atlas.gd").write_text("\n".join(out + ["}", ""]))

    if "--brand" in sys.argv:
        brand(ROOT / "docs/brand")
    if "--steam" in sys.argv:
        steam(ROOT / "docs/steam")
    if "--preview" in sys.argv:
        d = Path(sys.argv[sys.argv.index("--preview") + 1])
        bg = (52, 38, 84, 255)
        png(d / "sheet.png", 256, h, lambda x, y: (*RGB[px[x, y]], 255) if (x, y) in px else bg, 5)
        png(d / "title.png", art.w, art.h, look(art), 2)
        png(d / "marsh.png", wet.w, wet.h, look(wet), 2)
        png(d / "orchard.png", late.w, late.h, look(late), 2)
        new = Grid(250, 150)
        x = 14
        for n in ("monk", "windfall", "wasp", "bushel", "rootling"):
            for f in SPRITES[n]:
                put(new, f, x + f.w // 2, 34)
                x += f.w + 3
        for i, n in enumerate(("icon_bell", "icon_buckle")):
            put(new, SPRITES[n][0], 12 + i * 16, 56)
        for i in range(3):
            put(new, SPRITES["root"][i], 60 + i * 28, 66)
        put(new, SPRITES["queen"][0], 170, 80), put(new, SPRITES["queen"][1], 222, 80)
        put(new, SPRITES["oldtree"][0], 45, 146), put(new, SPRITES["oldtree"][1], 122, 146)
        put(new, SPRITES["warden"][0], 200, 146)
        png(d / "new.png", new.w, new.h, look(new, bg), 6)
        png(d / "word.png", word.w, word.h, look(word, bg), 8)
        png(d / "icon.png", 64, 64, look(ico), 10)
        png(d / "font.png", fx, 6, lambda x, y: (255, 255, 255, 255) if (x, y) in fpx else bg, 4)
    print(f"{len(SPRITES)} sprites, {sum(map(len, SPRITES.values()))} frames, sheet 256x{h * 2}, {len(PAL)} colours")


if __name__ == "__main__":
    main()
