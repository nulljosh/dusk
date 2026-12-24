#!/usr/bin/env python3
"""Measures each recorded line and writes tools/guide/times.json: how long its shot runs. python3 tools/guide/times.py"""
import json, subprocess
from pathlib import Path

here = Path(__file__).parent
AFTER = {"cold": .5, "stand": .25, "bats": 1.3, "keg": .5, "boom": 1.2, "secret": .5, "low": .2, "win": 1.2, "stay": 1.6, "bye": 2.2}
times = {}
for line in json.loads((here / "script.json").read_text()):
    clip = here / "voice" / (line["id"] + ".mp3")
    long = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", clip], capture_output=True, text=True).stdout
    times[line["id"]] = round(float(long) + line.get("wait", .1) + AFTER.get(line["id"], .45), 2)
(here / "times.json").write_text(json.dumps(times, indent=1) + "\n")
print(times, "total", round(sum(times.values()), 1))
