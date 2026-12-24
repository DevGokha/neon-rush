#!/usr/bin/env bash
# Build in an isolated Linux x86-64 cloud workspace.
set -euo pipefail
cd "$(dirname "$0")"
export HOME="$PWD/.tools"
export XDG_DATA_HOME="$HOME/data" XDG_CACHE_HOME="$HOME/cache" XDG_CONFIG_HOME="$HOME/config"
templates="$XDG_DATA_HOME/godot/export_templates/4.4.1.stable"
mkdir -p "$templates" build
touch "$HOME/.gdignore" build/.gdignore
release=https://github.com/godotengine/godot-builds/releases/download/4.4.1-stable
engine=Godot_v4.4.1-stable_linux.x86_64
if [[ ! -x "$HOME/$engine" ]]; then
  curl -fLsS --retry 3 "$release/$engine.zip" -o "$HOME/engine.zip"
  unzip -oq "$HOME/engine.zip" -d "$HOME"
fi
if [[ ! -f "$templates/web_nothreads_release.zip" ]]; then
  curl -fLsS --retry 3 "$release/Godot_v4.4.1-stable_export_templates.tpz" -o "$HOME/templates.tpz"
  unzip -joq "$HOME/templates.tpz" 'templates/web*zip' -d "$templates"
fi
"$HOME/$engine" --headless --import
timeout 30 "$HOME/$engine" --headless --script test.gd
"$HOME/$engine" --headless --export-release Web build/index.html
exec python3 -m http.server 3000 --bind 0.0.0.0 --directory build
