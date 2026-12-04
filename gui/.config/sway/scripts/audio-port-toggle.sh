#!/bin/bash
# Speakers ↔ Headphones on the built-in card (both are ports of one sink).
# Manual because the T470s jack sense is dead → no auto-switch on plug-in
# (see ~/.config/wireplumber/acp-paths-override.sh).

sink=$(pactl get-default-sink)
active=$(pactl list sinks | awk -v s="$sink" '
    $1 == "Name:" { cur = $2 }
    cur == s && $1 == "Active" && $2 == "Port:" { print $3; exit }')

if [[ "$active" == *headphones* ]]; then
    next=analog-output-speaker; label=Speakers
else
    next=analog-output-headphones; label=Headphones
fi

pactl set-sink-port "$sink" "$next" && notify-send -t 1500 "Audio" "$label" 2>/dev/null
