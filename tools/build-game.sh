#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
OUTPUT="$ROOT/build/linux/CinderforgeGame.x86_64"

if [[ "$GODOT_BIN" == */* ]]; then
  if [[ ! -x "$GODOT_BIN" ]]; then
    echo "Godot executable not found or not executable: $GODOT_BIN" >&2
    exit 2
  fi
elif ! command -v "$GODOT_BIN" >/dev/null 2>&1; then
  echo "Godot 4.8 was not found. Set GODOT_BIN=/path/to/Godot_v4.8-stable_linux.x86_64." >&2
  exit 2
fi

VERSION="$("$GODOT_BIN" --headless --version 2>&1 | head -n 1)"
if [[ "$VERSION" != 4.8* ]]; then
  echo "Cinderforge requires Godot 4.8; found: $VERSION" >&2
  exit 2
fi

mkdir -p "$(dirname "$OUTPUT")"
"$GODOT_BIN" --headless --path "$ROOT" --export-release "Linux/X11" "$OUTPUT"
if [[ ! -s "$OUTPUT" ]]; then
  echo "Godot export did not produce the expected game executable: $OUTPUT" >&2
  exit 1
fi

chmod +x "$OUTPUT"
"$OUTPUT" --headless --quit-after 2
printf 'Cinderforge game built and smoke-tested: %s\n' "$OUTPUT"
