#!/bin/bash
# F12 quick-actions menu (tofi): VPN/Tailscale status + shortcuts to remote/TUI tools.
#
# VPN — mihomo systemd service (infra role mihomo): the entry shows whether it runs and
# which server the PROXY group uses; click opens the web panel (switch servers there).
#
# Tailscale `up`/`down` need root and prompt for a password interactively — tofi has
# no TTY for that, so the toggle opens in a terminal and the password is typed there.

if systemctl is-active --quiet mihomo; then
    vpn_now=$(curl -s -m 1 http://127.0.0.1:9090/proxies/PROXY | jq -r '.now // empty')
    vpn_status="VPN  ON${vpn_now:+ · $vpn_now}"
else
    vpn_status="VPN  OFF"
fi
ts_status=$(tailscale status --json 2>/dev/null | jq -r 'if .BackendState == "Running" then "Tailscale  UP" else "Tailscale  OFF" end')

port=$(pactl list sinks | grep -q "Active Port: analog-output-headphones" && echo "Headphones" || echo "Speakers")

choice=$(printf "%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n" \
    "Desktop → SSH + Zellij" \
    "$vpn_status — panel" \
    "$ts_status — toggle" \
    "Audio → wiremix" \
    "Output: $port — toggle" \
    "Display → wdisplays" \
    "Bluetooth → bluetui" \
    "Reset focus → ghostty paste (stale clipboard)" \
    "Log out → sddm login screen (pick sway/GNOME)" \
    | tofi)

case "$choice" in
    "Desktop"*)
        ghostty --class=app.tui.popup -e zsh -ic desktop
        ;;
    "VPN"*)
        xdg-open http://127.0.0.1:9090/ui
        ;;
    "Tailscale"*)
        if [[ "$ts_status" == *UP* ]]; then
            ghostty --class=app.tui.popup -e sudo tailscale down
        else
            ghostty --class=app.tui.popup -e sudo tailscale up
        fi
        ;;
    "Audio"*)
        ghostty --class=app.tui.popup -e wiremix
        ;;
    "Output"*)
        ~/.config/sway/scripts/audio-port-toggle.sh
        ;;
    "Display"*)
        wdisplays
        ;;
    "Bluetooth"*)
        ghostty --class=app.tui.popup -e bluetui
        ;;
    "Reset focus"*)
        ~/.config/sway/scripts/focus-reset.sh
        ;;
    "Log out"*)
        ~/.config/sway/scripts/logout.sh
        ;;
esac
