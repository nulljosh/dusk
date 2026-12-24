#!/usr/bin/env python3
"""Joins the cut parts, in order, into guide-1080p.mp4, guide-720p.mp4 and guide.vtt. python3 tools/guide/join.py PARTS OUT"""
import json, subprocess, sys
from pathlib import Path

parts, out = Path(sys.argv[1]).resolve(), Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
names = sorted(p.stem for p in parts.glob("*.json"))
assert names == ["a", "b", "c", "d"], names
stamp = lambda s: "%02d:%02d:%06.3f" % (s // 3600, s // 60 % 60, s % 60)
vtt, clock = ["WEBVTT", ""], 0.0
for n in names:
    part = json.loads((parts / f"{n}.json").read_text())
    for a, b, words in part["cues"]:
        vtt += [f"{stamp(clock + a)} --> {stamp(clock + b)}", words, ""]
    clock += part["seconds"]
(out / "guide.vtt").write_text("\n".join(vtt))
(parts / "sound.txt").write_text("".join(f"file '{parts / n}.wav'\n" for n in names))
for size, rate in (("1080p", "192k"), ("720p", "128k")):
    (parts / "film.txt").write_text("".join(f"file '{parts / n}-{size}.mp4'\n" for n in names))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", parts / "film.txt", "-f", "concat", "-safe", "0", "-i", parts / "sound.txt",
                    "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-af", f"afade=t=out:st={clock - .5:.3f}:d=0.5", "-c:a", "aac", "-b:a", rate, "-movflags", "+faststart", out / f"guide-{size}.mp4"], check=True)
print("GUIDE DONE", round(clock, 1), "seconds")
