#!/usr/bin/env bash
# Раскладка клавиатуры для waybar капсом: "English (US)" -> "US", класс "us".
# Первая строка печатается сразу, дальше скрипт слушает события sway и печатает
# новую строку на смену раскладки — без interval-опроса (см. planning п. 55).
set -u

active() {
    swaymsg -t get_inputs 2>/dev/null |
        jq -r '[.[] | select(.type == "keyboard" and (.xkb_active_layout_name // "") != "")]
               [0].xkb_active_layout_name // empty'
}

emit() {
    local name short cls
    name=$(active)
    [ -n "$name" ] || return 0
    short=$(sed -n 's/.*(\(.*\))/\1/p' <<<"$name")
    [ -n "$short" ] || short=$name
    cls=$(tr '[:upper:]' '[:lower:]' <<<"$short")
    short=$(tr '[:lower:]' '[:upper:]' <<<"$short")
    printf '{"text":"%s","class":"%s","tooltip":"%s"}\n' "$short" "$cls" "$name"
}

emit
swaymsg -t subscribe -m '["input"]' 2>/dev/null | while read -r line; do
    case $line in
        *xkb_layout*) emit ;;
    esac
done
