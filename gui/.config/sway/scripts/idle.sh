#!/bin/bash
# Idle policy: lock the screen, then close the session on battery.
#
# The laptop travels to public places, so on battery the screen locks early and the
# session is closed after a long idle. On AC only the lock applies: a build or a
# long-running job at home must survive.
#
# Locking is the security boundary (swaylock asks for the account password). Logout is
# extra: `swaymsg exit` ends the session, greetd+tuigreet shows the greeter, where the
# password and the session (sway/GNOME) are chosen again. Downside: a logout kills
# unsaved work, so it only happens on battery, and only after 30 minutes of nobody
# touching the machine.

# swaylock — цвета и геометрия uiu в ~/.config/swaylock/config (stow).
# -f отдаёт терминал после блокировки, поэтому swayidle -w не ждёт разблокировки.
lock='swaylock -f'

online=0
for d in /sys/class/power_supply/*/; do
    [ "$(cat "$d/type" 2>/dev/null)" = "Mains" ] && online=$(cat "$d/online" 2>/dev/null)
done

if [ "$online" = "1" ]; then
    lock_after=600      # 10 min on AC
    logout_after=0      # no auto-logout at home
else
    lock_after=180      # 3 min on battery
    logout_after=1800   # 30 min → greeter
fi

args=(-w
    timeout "$lock_after" "$lock"
    timeout "$((lock_after + 60))" 'swaymsg "output * dpms off"'
    resume 'swaymsg "output * dpms on"'
    before-sleep "$lock"
)
if [ "$logout_after" -gt 0 ]; then
    args+=(timeout "$logout_after" 'swaymsg exit')
fi

exec swayidle "${args[@]}"
