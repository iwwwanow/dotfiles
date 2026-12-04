#!/usr/bin/env bash
# waybar с темой uiu, а без неё — с запасным стилем. style.css импортирует цвета
# из ~/.local/share/uiu/waybar/colors.css, и если файла нет (uiu не поставлен —
# bootstrap dotfiles, шаг 12), GTK отбрасывает style.css целиком: бар без стилей.
COLORS="$HOME/.local/share/uiu/waybar/colors.css"
if [ -f "$COLORS" ]; then
    exec waybar "$@"
fi
exec waybar -s "$HOME/.config/waybar/style-fallback.css" "$@"
