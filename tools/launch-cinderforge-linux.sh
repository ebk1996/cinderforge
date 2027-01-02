#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_SOURCE="$ROOT/export_templates/4.8.stable/linux_release.x86_64"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/4.8.stable"

if [[ ! -x "$ROOT/CinderforgeEditor" ]]; then
  echo "CinderforgeEditor is missing beside this launcher." >&2
  exit 2
fi
if [[ ! -d "$ROOT/Workspace" ]]; then
  echo "Workspace folder is missing beside this launcher." >&2
  exit 2
fi
if [[ ! -s "$TEMPLATE_SOURCE" ]]; then
  echo "Bundled Linux export template is missing. Re-download the complete Cinderforge package." >&2
  exit 2
fi

mkdir -p "$TEMPLATE_DIR"
install -m 0644 "$TEMPLATE_SOURCE" "$TEMPLATE_DIR/linux_release.x86_64"
if [[ -f "$ROOT/export_templates/4.8.stable/version.txt" ]]; then
  install -m 0644 "$ROOT/export_templates/4.8.stable/version.txt" "$TEMPLATE_DIR/version.txt"
fi

exec "$ROOT/CinderforgeEditor" --editor --path "$ROOT/Workspace" "$@"
