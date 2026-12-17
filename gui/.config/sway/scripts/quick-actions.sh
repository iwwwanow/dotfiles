#!/bin/bash
# Quick-actions menu (tofi), opened by F12 and the waybar `...` button.
#
# Entry IDs follow `scope: short action title`; the runtime state is appended after
# " · " and is not part of the ID — matching below strips it first. Known scopes:
# window, layout, workspace, scratchpad, app, network, audio, display, bluetooth, system.
#
# VPN — mihomo systemd service (infra role mihomo): the entry shows whether it runs and
# which server the PROXY group uses; click opens the web panel (switch servers there).
#
# Tailscale `up`/`down` need root and prompt for a password interactively — tofi has
# no TTY for that, so the toggle opens in a terminal and the password is typed there.

if systemctl is-active --quiet mihomo; then
    vpn_now=$(curl -s -m 1 http://127.0.0.1:9090/proxies/PROXY | jq -r '.now // empty')
    vpn_state=" · on${vpn_now:+ ${vpn_now,,}}"
else
    vpn_state=" · off"
fi
if tailscale status --json 2>/dev/null | jq -e '.BackendState == "Running"' >/dev/null; then
    ts_state=" · up"
else
    ts_state=" · off"
fi

port=$(pactl list sinks | grep -q "Active Port: analog-output-headphones" && echo "headphones" || echo "speakers")

# Focused window state (one tree query): float, fullscreen and the active layout.
tree=$(swaymsg -t get_tree)
focused_id=$(jq -r '.. | objects | select(.focused? == true) | select(.pid? != null) | .id' <<<"$tree" | head -n1)
win_float=""
win_full=""
layout_now=""
if [[ -n $focused_id ]]; then
    focused=$(jq -c --argjson id "$focused_id" '.. | objects | select(.id? == $id)' <<<"$tree" | head -n1)
    parent=$(jq -c --argjson id "$focused_id" \
        '[.. | objects | select((((.nodes // []) + (.floating_nodes // [])) | map(.id)) | index($id))] | first' <<<"$tree")
    [[ $(jq -r '.fullscreen_mode // 0' <<<"$focused") != 0 ]] && win_full=" · on" || win_full=" · off"
    [[ $(jq -r '.type' <<<"$parent") == floating_con ]] && win_float=" · floating" || win_float=" · tiled"
    layout_now=$(jq -r '.layout // "none"' <<<"$parent")
fi
[[ $layout_now == tabbed ]] && tabbed_state=" · current" || tabbed_state=""
[[ $layout_now == stacking ]] && stacking_state=" · current" || stacking_state=""

# Floating zellij window (planning п. 57): off = no window, hidden = in scratchpad.
scratch_state=" · $(jq -r --arg id app.tui.zellij-floating \
    '[.. | objects | select(.app_id? == $id)] | first | if . == null then "off" elif .visible then "shown" else "hidden" end' <<<"$tree")"

choice=$(printf '%s\n' \
    "window: fullscreen${win_full}" \
    "window: float${win_float}" \
    "window: close" \
    "layout: tabbed${tabbed_state}" \
    "layout: stacking${stacking_state}" \
    "scratchpad: zellij${scratch_state}" \
    "network: vpn${vpn_state}" \
    "network: tailscale${ts_state}" \
    "network: ssh desktop" \
    "audio: mixer" \
    "audio: output · ${port}" \
    "display: arrange" \
    "bluetooth: manage" \
    "system: reset focus" \
    "system: suspend" \
    "system: log out" \
    | tofi)

id=${choice%% · *}
case "$id" in
    "window: close")
        swaymsg kill
        ;;
    "window: fullscreen")
        swaymsg fullscreen toggle
        ;;
    "window: float")
        swaymsg floating toggle
        ;;
    "layout: tabbed")
        swaymsg layout tabbed
        ;;
    "layout: stacking")
        swaymsg layout stacking
        ;;
    "scratchpad: zellij")
        ~/.local/bin/zellij-floating
        ;;
    "network: vpn")
        xdg-open http://127.0.0.1:9090/ui
        ;;
    "network: tailscale")
        if [[ "$ts_state" == *up ]]; then
            ghostty --class=app.tui.popup -e sudo tailscale down
        else
            ghostty --class=app.tui.popup -e sudo tailscale up
        fi
        ;;
    "network: ssh desktop")
        ghostty --class=app.tui.popup -e zsh -ic desktop
        ;;
    "audio: mixer")
        ghostty --class=app.tui.popup -e wiremix
        ;;
    "audio: output")
        ~/.config/sway/scripts/audio-port-toggle.sh
        ;;
    "display: arrange")
        wdisplays
        ;;
    "bluetooth: manage")
        ghostty --class=app.tui.popup -e bluetui
        ;;
    "system: reset focus")
        ~/.config/sway/scripts/focus-reset.sh
        ;;
    "system: suspend")
        systemctl suspend
        ;;
    "system: log out")
        ~/.config/sway/scripts/logout.sh
        ;;
esac
