#!/bin/sh
# Under a minute, no window: does it compile, and do the rules hold? sh tools/quick.sh
cd "$(dirname "$0")/.."
G="${GODOT:-$HOME/Applications/Godot.app/Contents/MacOS/Godot}"
GUARD="$HOME/Documents/Josh/Code/vancouvervice/tools/vv_guard.sh"  # one Godot at a time on the 8 GB iMac
run() { if [ -f "$GUARD" ]; then sh "$GUARD" --max 50 -- "$G" --headless --path . "$@"; else "$G" --headless --path . "$@"; fi; }
run --import 2>&1 | grep -E "SCRIPT ERROR|res://.*gd:" && exit 1
run -- --check rules 2>&1 | grep -E "FAIL|SCRIPT ERROR|res://.*gd:|CHECK DONE"
