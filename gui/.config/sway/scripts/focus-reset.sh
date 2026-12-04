#!/bin/bash
# Reset keyboard focus on the current window: ghostty (GTK4) keeps its own copy of the
# clipboard after writing it (OSC 52 from zellij/nvim/codex, ctrl+shift+c, copy-on-select)
# and stops seeing external copies until it loses and regains focus. A focus out/in cycle
# drops that stale local clipboard, so `ctrl+shift+v` pastes fresh again — until the next
# in-terminal copy. Upstream bug, details: docs/diary/2026-11-29_ghostty-stale-clipboard-gtk.md

debug() { [[ -n $DEBUG ]] && echo "$@" >&2; }

tree=$(swaymsg -t get_tree)
cur=$(jq -r '.. | objects | select(.focused? == true) | .id' <<<"$tree" | head -n1)
[[ -z $cur ]] && exit 0

# 1. Another window that is visible right now — no layout change at all.
other=$(jq -r --argjson cur "$cur" '
    [.. | objects | select(.pid? != null and .visible? == true and .id != $cur) | .id]
    | first // empty' <<<"$tree")

# 2. Otherwise a sibling in the same workspace: in a tabbed/stacked layout it is hidden,
#    so focusing it flickers for ~80ms, but the focus cycle is still real.
if [[ -z $other ]]; then
    other=$(jq -r --argjson cur "$cur" '
        [.. | objects | select(.type? == "workspace" and any(.. | objects; .id? == $cur))
           | .. | objects | select(.pid? != null and .id != $cur) | .id]
        | first // empty' <<<"$tree")
fi

if [[ -n $other ]]; then
    debug "bounce via window $other"
    swaymsg -q "[con_id=$other] focus"
    sleep 0.08
    swaymsg -q "[con_id=$cur] focus"
else
    # 3. Single window in the session: hop to the previous workspace and back.
    debug "bounce via workspace back_and_forth"
    ws_before=$(swaymsg -t get_workspaces | jq -r '.[] | select(.focused) | .name')
    swaymsg -q workspace back_and_forth
    sleep 0.08
    ws_mid=$(swaymsg -t get_workspaces | jq -r '.[] | select(.focused) | .name')
    swaymsg -q workspace back_and_forth
    if [[ $ws_mid == "$ws_before" ]]; then
        notify-send -u low -t 2500 -i edit-paste "Focus reset" \
            "No second window or workspace to switch to — switch windows by hand"
        exit 0
    fi
fi

notify-send -u low -t 900 -i edit-paste "Focus reset" "ghostty clipboard refreshed"
