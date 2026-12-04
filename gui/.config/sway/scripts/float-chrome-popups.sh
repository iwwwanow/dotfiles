#!/bin/bash
# Float Chrome window.open() popups (OAuth of any provider, 3-D Secure, "share"
# dialogs…) so they don't get tiled and squeeze the main window.
#
# Wayland has no window_role/window_type (the X11-era [window_role="pop-up"]
# rule has nothing to match) and popups share app_id with the main window.
# Signal used instead: a popup is born on about:blank, so its FIRST title is
# "Untitled - Google Chrome", and it arrives before the first configure
# (rect 0×0). Regular new windows start as "New Tab" or the page title.
#
# Why not a for_window rule: sway re-checks for_window on every title change,
# and an existing window briefly shows "Untitled" while a new tab opens in it
# (e.g. :LivePreview start → xdg-open) — the rule then floated the main window.
# The rect==0 check limits the match to the moment the window is born.
# Observed 2026-11-15 via swaymsg -t subscribe '["window"]'.
swaymsg -t subscribe -m '["window"]' | jq --unbuffered -r '
  select(.change == "title"
         and .container.app_id == "google-chrome"
         and .container.rect.width == 0
         and .container.name == "Untitled - Google Chrome")
  | .container.id' | while read -r id; do
  swaymsg "[con_id=$id] floating enable, move position center" >/dev/null
done
