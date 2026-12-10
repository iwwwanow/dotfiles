#!/bin/bash
. "$(dirname "$0")/_workspaces.sh"

current_workspace=$(swaymsg -t get_workspaces | jq '.[] | select(.focused == true) | .num')
new_workspace=$(ws_clamp "$((current_workspace - 1))")

if [ "$new_workspace" -eq "$current_workspace" ]; then
    exit 0
fi

swaymsg move container to workspace $new_workspace
swaymsg workspace $new_workspace