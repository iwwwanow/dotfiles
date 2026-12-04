#!/bin/sh
# tofi-drun prints the selected .desktop Exec line. Hand it to sway as ONE string so
# sway's `sh -c` parses the desktop-entry quoting. The old `tofi-drun | xargs swaymsg exec --`
# re-split it with xargs' own quote rules and broke any Exec with escaped quotes (Happ.desktop).
cmd=$(tofi-drun) || exit
[ -n "$cmd" ] && exec swaymsg exec -- "$cmd"
