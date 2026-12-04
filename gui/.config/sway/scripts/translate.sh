#!/usr/bin/env bash
# Translate selected text and show the result as a notification ($mod+t).
# Source: primary selection (just highlight text), falls back to clipboard.
# Direction: Cyrillic → en, anything else → ru.
# Left click on the notification copies the translation (dunst: do_action).

TAG="x-dunst-stack-tag:translate"

notify() { notify-send -a translate -h "string:$TAG" "$@"; }

for dep in curl jq; do
  if ! command -v "$dep" &>/dev/null; then
    notify -u critical "Перевод" "$dep не установлен"
    exit 1
  fi
done

text=$(wl-paste --primary --no-newline 2>/dev/null)
[[ -z "${text//[[:space:]]/}" ]] && text=$(wl-paste --no-newline 2>/dev/null)
if [[ -z "${text//[[:space:]]/}" ]]; then
  notify "Перевод" "нет выделенного текста"
  exit 0
fi

if grep -q '[А-Яа-яЁё]' <<<"$text"; then target=en; else target=ru; fi

# Same endpoint translate-shell uses, called directly: trans waits out a 2s
# read timeout + IPv4 retry on every call (~6s), so after a network blip it
# kept overrunning its budget. Plain http — over https Google answers 429
# to this IP.
response=$(curl -sS -4 --max-time 4 --retry 2 --retry-all-errors --retry-delay 1 \
  -w '\n%{http_code}' -G 'http://translate.googleapis.com/translate_a/single' \
  -d client=gtx -d sl=auto -d "tl=$target" -d dt=t --data-urlencode "q=$text" 2>&1)
code=${response##*$'\n'}
body=${response%$'\n'*}

case $code in
  200) result=$(jq -r '[.[0][] | .[0] // empty] | join("")' <<<"$body" 2>/dev/null) ;;
  429) err="Google ограничил запросы (429) — подожди или смени IP/VPN" ;;
  000) err="нет соединения: ${body##*curl: }" ;;
  *) err="ошибка HTTP $code" ;;
esac
if [[ -z "$result" ]]; then
  notify -u critical "Перевод" "${err:-пустой ответ от Google}"
  exit 1
fi

# Log the pair for future Anki import: TSV "english<TAB>russian<TAB>date",
# one line per unique english side (tabs/newlines flattened to spaces).
VOCAB="${TRANSLATE_VOCAB:-$HOME/Projects/iwwwanow_notes/knowledge/list.vocabulary.tsv}"
if [[ -d "$(dirname "$VOCAB")" ]]; then
  flat() { tr '\t\n' '  ' <<<"$1" | sed 's/  */ /g; s/^ //; s/ $//'; }
  if [[ $target == en ]]; then en=$(flat "$result") ru=$(flat "$text"); else en=$(flat "$text") ru=$(flat "$result"); fi
  awk -F'\t' -v w="${en,,}" 'tolower($1) == w { found = 1; exit } END { exit !found }' "$VOCAB" 2>/dev/null ||
    printf '%s\t%s\t%s\n' "$en" "$ru" "$(date +%F)" >>"$VOCAB"
fi

# dunst runs with markup = full — escape so <, > and & render literally
escaped=$(sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' <<<"$result")

action=$(notify -t 15000 -A default=copy "→ $target" "$escaped")
[[ "$action" == default ]] && wl-copy -- "$result"
