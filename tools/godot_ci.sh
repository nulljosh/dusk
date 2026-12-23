#!/bin/sh
# Gets Godot on a Linux runner as ./godot-bin. "templates" also fetches what exports need.
set -e
V=4.7.2; B=https://github.com/godotengine/godot-builds/releases/download/$V-stable
curl -fsSLO $B/Godot_v$V-stable_linux.x86_64.zip
unzip -q Godot_v$V-stable_linux.x86_64.zip && mv Godot_v$V-stable_linux.x86_64 godot-bin && rm Godot_v$V-stable_linux.x86_64.zip
if [ "$1" = templates ]; then
  curl -fsSLO $B/Godot_v$V-stable_export_templates.tpz && unzip -q Godot_v$V-stable_export_templates.tpz
  mkdir -p ~/.local/share/godot/export_templates && mv templates ~/.local/share/godot/export_templates/$V.stable
  rm Godot_v$V-stable_export_templates.tpz
fi
./godot-bin --headless --path . --import
