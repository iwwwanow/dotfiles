#!/bin/bash
# Builds an ACP paths dir for WirePlumber (ACP_PATHS_DIR, see the wireplumber.service
# drop-in): symlinks to every stock path file, plus a patched analog-output-headphones.conf.
#
# T470s jack sense is dead (`Headphone Jack = off` even when plugged, survives reboot —
# docs/diary/2026-09-26_headphones-jack-sense.md). ACP then marks the headphones port
# `not available`, and WirePlumber 0.5 refuses to link anything to a sink whose active
# route is unavailable (linking-utils.lua haveAvailableRoutes): streams without an
# explicit target fail with "no target node available" (Chrome silent, Telegram fine).
# Patch: jack states no longer affect availability → port is `unknown`, like Speakers.
#
# Rebuilt on every wireplumber start, so pipewire upgrades are picked up automatically.

src=/usr/share/alsa-card-profile/mixer/paths
dst=${1:?usage: $0 <dir>}

rm -rf "$dst" && mkdir -p "$dst"
ln -s "$src"/* "$dst"/

rm "$dst/analog-output-headphones.conf"
# every [Jack ...] section (Headphone, Dock Headphone, ... — all report `off` here)
awk '{ print } /^\[Jack / { print "state.plugged = unknown"; print "state.unplugged = unknown" }' \
    "$src/analog-output-headphones.conf" > "$dst/analog-output-headphones.conf"
