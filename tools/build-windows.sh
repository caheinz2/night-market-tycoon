#!/usr/bin/env bash
# Builds build/NightMarketTycoon.exe and a zip of it. Works on Linux.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$root/build"; rm -f "$root"/build/NightMarketTycoon.*
godot="${GODOT:-godot}"
"$godot" --headless --path "$root/game" --import
"$godot" --headless --path "$root/game" --export-release Windows "$root/build/NightMarketTycoon.exe"
[ -s "$root/build/NightMarketTycoon.exe" ] || { echo "no exe was made"; exit 1; }
cd "$root/build" && python3 -m zipfile -c NightMarketTycoon.zip NightMarketTycoon.exe
ls -l "$root/build"
