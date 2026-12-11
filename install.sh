#!/usr/bin/env bash
# Installs the Earthrise Ghostty setup into ~/.config/ghostty, backing up anything it replaces.
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
dst="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty"
stamp="$(date +%Y%m%d-%H%M%S)"
mkdir -p "$dst/shaders"
for f in config.ghostty earthrise.jpg earthrise-soft.jpg shaders/starfield.glsl shaders/cursor_warp.glsl shaders/cursor_warp.LICENSE; do
  if [ -e "$dst/$f" ] && ! cmp -s "$src/$f" "$dst/$f"; then
    cp "$dst/$f" "$dst/$f.bak-$stamp"
    echo "backed up $f -> $f.bak-$stamp"
  fi
  cp "$src/$f" "$dst/$f"
done
echo "installed to $dst - reload Ghostty with ctrl+shift+, (or restart it)"
