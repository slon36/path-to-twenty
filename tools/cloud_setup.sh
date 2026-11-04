#!/bin/bash
# Setup script for the Claude Code cloud environment (paste into Environment → Setup script).
# Installs Godot 4.7.2 (Linux) into ~/godot once; the environment cache keeps it ~7 days.
GODOT_VER="4.7.2-stable"
DIR="$HOME/godot"
if [ ! -x "$DIR/godot" ]; then
  mkdir -p "$DIR" && cd "$DIR" && \
  curl -fsSL -o godot.zip "https://github.com/godotengine/godot-builds/releases/download/${GODOT_VER}/Godot_v${GODOT_VER}_linux.x86_64.zip" && \
  unzip -q -o godot.zip && mv -f "Godot_v${GODOT_VER}_linux.x86_64" godot && chmod +x godot && rm -f godot.zip || true
fi
ln -sf "$DIR/godot" /usr/local/bin/godot 2>/dev/null || true
"$DIR/godot" --version 2>/dev/null || true
exit 0
