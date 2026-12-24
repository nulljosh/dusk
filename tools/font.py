#!/usr/bin/env python3
"""Turns the game's letters into site/lantern.woff2. uv run --with fonttools --with brotli tools/font.py"""
from pathlib import Path
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from art import FONT

U = 100  # units a pixel
glyphs, widths, cmap = {}, {}, {}


def draw(rows):
    pen = TTGlyphPen(None)
    for y, row in enumerate(rows):
        x = 0
        while x < len(row):
            if row[x] != "#":
                x += 1
                continue
            end = x
            while end < len(row) and row[end] == "#":
                end += 1
            top, low = (6 - y) * U, (5 - y) * U
            pen.moveTo((x * U, low)), pen.lineTo((x * U, top)), pen.lineTo((end * U, top)), pen.lineTo((end * U, low)), pen.closePath()
            x = end
    return pen.glyph()


glyphs[".notdef"], widths[".notdef"] = draw(["###"] * 6), (4 * U, 0)
glyphs["space"], widths["space"], cmap[32] = draw([]), (3 * U, 0), "space"
for c, rows in FONT.items():
    n = "u%04x" % ord(c)
    glyphs[n], widths[n], cmap[ord(c)] = draw(rows), ((len(rows[0]) + 1) * U, min(r.find("#") for r in rows if "#" in r) * U), n
    cmap[ord(c.lower())] = n
cmap[0x2019] = cmap[ord("'")]
f = FontBuilder(8 * U, isTTF=True)
f.setupGlyphOrder(list(glyphs)), f.setupCharacterMap(cmap), f.setupGlyf(glyphs), f.setupHorizontalMetrics(widths)
f.setupHorizontalHeader(ascent=7 * U, descent=-U), f.setupNameTable({"familyName": "Lantern", "styleName": "Regular"})
f.setupOS2(sTypoAscender=7 * U, sTypoDescender=-U, usWinAscent=7 * U, usWinDescent=U, sCapHeight=6 * U), f.setupPost()
f.font.flavor = "woff2"
out = Path(__file__).resolve().parent.parent / "site/lantern.woff2"
f.save(out)
print(len(glyphs), "letters,", out.stat().st_size, "bytes")
