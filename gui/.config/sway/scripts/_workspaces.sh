#!/bin/bash
# Workspace range shared by every navigation script (planning item 59 in
# iwwwanow_private): 1..7, start at 4, so the bar shows seven slots with the
# start in the middle. The clamp lives here only — the scripts used to
# disagree: prev jumped to 0, next had no upper bound, move-to-prev clamped
# only from below.
#
# Sourced: . "$(dirname "$0")/_workspaces.sh"

WS_MIN=1
WS_MAX=7
WS_START=4

# ws_clamp <number> — prints the number clamped to [WS_MIN, WS_MAX]
ws_clamp() {
    local n=$1
    if [ "$n" -lt "$WS_MIN" ]; then
        n=$WS_MIN
    elif [ "$n" -gt "$WS_MAX" ]; then
        n=$WS_MAX
    fi
    echo "$n"
}