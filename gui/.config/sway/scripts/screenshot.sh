#!/usr/bin/env bash
# Take a screenshot (area or fullscreen) and copy to both local and desktop clipboard.
# Usage: screenshot.sh [area|full]
set -euo pipefail

MODE="${1:-full}"
FILE=~/Pictures/screenshot-$(date +'%Y-%m-%d-%H%M%S').png

if [[ "$MODE" == "area" ]]; then
  grim -g "$(slurp)" "$FILE"
else
  grim "$FILE"
fi

wl-copy --type image/png < "$FILE"

# Push to desktop clipboard in background via existing ControlMaster connection.
# Fails silently if desktop is unreachable. Remote output goes to /dev/null: wl-copy
# forks a daemon that would otherwise hold the ssh channel open forever.
ssh -o BatchMode=yes -o ConnectTimeout=2 desktop "wl-copy --type image/png >/dev/null 2>&1" < "$FILE" &
disown

notify-send "Screenshot" "Saved and copied (local + desktop)"
