#!/usr/bin/env python3
"""Records tools/guide/script.json, one mp3 a line, through Turing's voice (ElevenLabs). Lines already recorded are kept
unless their words changed. Four lines a minute is all the service allows. python3 tools/guide/voice.py [id ...]"""
import hashlib, json, sys, time, urllib.error, urllib.request
from pathlib import Path

here = Path(__file__).parent
only = sys.argv[1:]
for line in json.loads((here / "script.json").read_text()):
    if only and line["id"] not in only:
        continue
    mark = hashlib.sha256(line["say"].encode()).hexdigest()[:12]
    out, note = here / "voice" / (line["id"] + ".mp3"), here / "voice" / (line["id"] + ".txt")
    if out.exists() and note.exists() and note.read_text() == mark:
        continue
    ask = urllib.request.Request("https://turing.jaybulb.com/api/speak", method="POST", data=json.dumps({"text": line["say"], "format": "mp3"}).encode(),
                                 headers={"content-type": "application/json", "user-agent": "lantern-jack-guide"})
    for go in range(12):
        try:
            sound = urllib.request.urlopen(ask, timeout=60).read()
            break
        except urllib.error.HTTPError as e:
            why = e.read().decode()[:80]
            if e.code != 429 or "today" in why:
                sys.exit(f"{line['id']}: {e.code} {why}")
            time.sleep(16)
    else:
        sys.exit(f"{line['id']}: still told to wait")
    out.write_bytes(sound)
    note.write_text(mark)
    print(line["id"], len(sound), flush=True)
print("VOICE DONE", flush=True)
