#!/bin/sh
# Puts the site live. The browser game, the trailer and the guide video are not in git, so they come from the newest good runs on GitHub.
# sh tools/site_deploy.sh [--keep]   --keep uses the play and film folders already here.
set -e
cd "$(dirname "$0")/.."
R=nulljosh/lantern-jack
newest() { gh run list -R $R --workflow "$1" --status success -L 1 --json databaseId -q '.[0].databaseId'; }
if [ "$1" != --keep ]; then
  W=$(mktemp -d); trap 'rm -rf "${W:?}"' EXIT
  gh run download "$(newest release.yml)" -R $R -n web -D "$W/play"
  gh run download "$(newest film.yml)" -R $R -n film-trailer -D "$W/film"
  gh run download "$(newest guide.yml)" -R $R -n guide -D "$W/guide"
  mkdir -p site/play site/film
  cp "$W"/play/* site/play/
  # The host takes files up to 25 MB.
  ffmpeg -loglevel error -y -i "$W/film/lanternjack-1080p.mp4" -vf scale=1280:-2:flags=area -c:v libx264 -preset medium -crf 25 -maxrate 4M -bufsize 8M -c:a aac -b:a 128k -movflags +faststart site/film/trailer.mp4
  ffmpeg -loglevel error -y -ss 13 -i "$W/film/lanternjack-1080p.mp4" -frames:v 1 site/film/poster.png
  sh tools/guide/split.sh "$W/guide"
fi
for f in site/play/index.html site/play/index.wasm.bin site/film/trailer.mp4 site/film/poster.png site/film/guide.json site/film/guide.png site/film/guide.vtt; do [ -s "$f" ] || { echo "missing $f" >&2; exit 1; }; done
python3 - <<'PY' || { echo "the guide video has missing pieces: sh tools/guide/split.sh DIR" >&2; exit 1; }
import json, os, sys
sizes = json.load(open("site/film/guide.json"))
sys.exit(not sizes or any(not os.path.isfile(p) or os.path.getsize(p) != n for p, n in ((f"site/film/guide.mp4.{i}.bin", n) for i, n in enumerate(sizes))))
PY
[ "$(wc -c < site/film/trailer.mp4)" -lt 26000000 ] || { echo "trailer over 25 MB" >&2; exit 1; }
cd site && wrangler deploy
