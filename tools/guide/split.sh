#!/bin/sh
# Puts the guide video in site/film in pieces of 1 MB, since the host takes files up to 25 and site/worker.js holds one at a time.
# sh tools/guide/split.sh DIR, where DIR holds guide-720p.mp4, guide.vtt and poster.png
set -e
cd "$(dirname "$0")/../.."
mkdir -p site/film
rm -f site/film/guide.json site/film/guide.mp4.*.bin
cp "$1/guide.vtt" site/film/guide.vtt; cp "$1/poster.png" site/film/guide.png
python3 - "$1/guide-720p.mp4" <<'PY'
import json, sys
data, size, sizes = open(sys.argv[1], "rb").read(), 1_000_000, []
for i in range(0, len(data), size):
    piece = data[i:i + size]
    open(f"site/film/guide.mp4.{len(sizes)}.bin", "wb").write(piece)
    sizes.append(len(piece))
json.dump(sizes, open("site/film/guide.json", "w"))
print("guide in", len(sizes), "pieces,", len(data), "bytes")
PY
