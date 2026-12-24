#!/usr/bin/env python3
"""Hands the website the game's own sprites, name and icon: python3 tools/site_art.py (after tools/art.py --brand)."""
import json, pathlib, re, shutil
from art import fit, icon
ROOT = pathlib.Path(__file__).parent.parent
rows = re.findall(r'"(\w+)": \[(Rect2[^\]]*)\]', (ROOT / "scripts/atlas.gd").read_text().split("const PROPS")[0])
art = {n: [[int(float(v)) for v in r.split(",")] for r in re.findall(r"Rect2\(([^)]*)\)", rects)] for n, rects in rows if not n.startswith(("shadow", "kept"))}
(ROOT / "site/atlas.js").write_text("// Written by tools/site_art.py. Do not edit.\nconst ART=" + json.dumps(art, separators=(",", ":")) + ";\n")
shutil.copy(ROOT / "art/sprites.png", ROOT / "site/img/sprites.png")
for a, b in (("art/wordmark.png", "img/wordmark.png"), ("art/wordmark_tall.png", "img/wordmark_tall.png"), ("icon.svg", "icon.svg"), ("docs/brand/social.png", "og.png")):
    shutil.copy(ROOT / a, ROOT / "site" / b)
fit(ROOT / "site/apple-touch-icon.png", icon(), 180, 180, 3)  # square, the phone rounds it
print(len(art), "sprites for the site")
