#!/bin/bash
# Log out of the sway session with a confirmation prompt.
#
# `swaymsg exit` ends sway, logind closes the session, and sddm shows the greeter again
# (Relogin=false in etc/sddm/10-local.conf) — that is where another session can be picked.
# Used by $mod+Shift+e (main.keymaps.conf) and the Fn+F12 quick-actions menu.

swaynag -t warning \
    -m 'Log out of the session? (sway exits, sddm shows the login screen)' \
    -b 'Log out' 'swaymsg exit' \
    -B 'Cancel' 'true'
