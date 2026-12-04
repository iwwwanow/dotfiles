#!/bin/bash
# $mod+p password picker (tofi + rbw, vault — Vaultwarden).
#
# Locked vault → `rbw unlock` asks the master password via pinentry (GUI under sway).
# The password is copied with --sensitive, so cliphist skips it (wl-paste sets
# CLIPBOARD_STATE=sensitive), and cleared after 45 s unless something else was copied.

rbw unlocked 2>/dev/null || rbw unlock || exit

entries=$(rbw list --fields id,name,user) || exit
# "name  ·  user" for tofi; the chosen line number maps back to the entry id
display=$(cut -f2- <<<"$entries" | sed 's/\t$//; s/\t/  ·  /')

choice=$(tofi --prompt-text "pass: " <<<"$display") || exit
n=$(grep -nxF -- "$choice" <<<"$display" | head -1 | cut -d: -f1)
[ -n "$n" ] || exit
id=$(sed -n "${n}p" <<<"$entries" | cut -f1)

pw=$(rbw get "$id") || exit
printf '%s' "$pw" | wl-copy --sensitive
notify-send -t 2000 "Password" "${choice%%  ·  *} — copied for 45 s" 2>/dev/null

sleep 45
[ "$(wl-paste -n 2>/dev/null)" = "$pw" ] && wl-copy --clear
