#!/bin/bash
# Waybar custom module: CPU + RAM, with per-core/temp/swap detail in tooltip.
#
# Two views in the bar, click toggles between them:
#   view 0 (default): CPU:{usage}%;RAM:{usage}%
#   view 1 (detail):  CPU:{avgFreq}GHz/{maxFreq}GHz;RAM:{used}/{total}GB
# Tooltip (always, both views): per-core usage+freq, full memory (incl. swap
# type), temperature.
#
# Usage:
#   cpu-ram.sh          -> emit one JSON line for waybar
#   cpu-ram.sh toggle    -> flip the view and ask waybar to refresh (on-click)

set -euo pipefail

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/waybar-cpu-ram-view"

if [[ "${1:-}" == "toggle" ]]; then
	view=$(cat "$STATE_FILE" 2>/dev/null || echo 0)
	echo $(( (view + 1) % 2 )) > "$STATE_FILE"
	pkill -RTMIN+8 waybar 2>/dev/null || true
	exit 0
fi

view=$(cat "$STATE_FILE" 2>/dev/null || echo 0)

# ---------- CPU usage: overall + per-core, sampled over a short delta ----------

read_cpu_stat() {
	grep -E '^cpu[0-9]* ' /proc/stat
}

mapfile -t sample1 < <(read_cpu_stat)
sleep 0.2
mapfile -t sample2 < <(read_cpu_stat)

cpu_usage_total=0
core_usage=()

for i in "${!sample1[@]}"; do
	read -r name u1 n1 s1 idle1 io1 irq1 sirq1 st1 _ <<<"${sample1[$i]}"
	read -r _    u2 n2 s2 idle2 io2 irq2 sirq2 st2 _ <<<"${sample2[$i]}"

	i1=$((idle1 + io1))
	i2=$((idle2 + io2))
	t1=$((u1 + n1 + s1 + i1 + irq1 + sirq1 + st1))
	t2=$((u2 + n2 + s2 + i2 + irq2 + sirq2 + st2))

	td=$((t2 - t1))
	idled=$((i2 - i1))
	usage=0
	if (( td > 0 )); then
		usage=$(( (100 * (td - idled)) / td ))
	fi

	if [[ "$name" == "cpu" ]]; then
		cpu_usage_total=$usage
	else
		core_usage+=("$usage")
	fi
done

# ---------- CPU frequency: per-core current + hardware max ----------

core_freq_ghz=()
freq_sum_khz=0
freq_count=0

for i in "${!core_usage[@]}"; do
	f="/sys/devices/system/cpu/cpu${i}/cpufreq/scaling_cur_freq"
	if [[ -r "$f" ]]; then
		khz=$(<"$f")
		core_freq_ghz+=("$(awk -v k="$khz" 'BEGIN{printf "%.1f", k/1000000}')")
		freq_sum_khz=$((freq_sum_khz + khz))
		freq_count=$((freq_count + 1))
	else
		core_freq_ghz+=("?")
	fi
done

avg_freq_ghz="0.0"
if (( freq_count > 0 )); then
	avg_freq_ghz=$(awk -v s="$freq_sum_khz" -v c="$freq_count" 'BEGIN{printf "%.1f", (s/c)/1000000}')
fi

max_freq_khz=$(cat /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq 2>/dev/null || echo 0)
max_freq_ghz=$(awk -v k="$max_freq_khz" 'BEGIN{printf "%.1f", k/1000000}')

# ---------- Memory (RAM + swap, bytes via `free -b` for precision) ----------

read -r _ mem_total mem_used _ _ mem_buffcache _ < <(free -b | awk '/^Mem:/')
read -r _ swap_total swap_used _ < <(free -b | awk '/^Swap:/')

to_gb() { awk -v b="$1" 'BEGIN{printf "%.1f", b/1073741824}'; }
to_pct() { awk -v u="$1" -v t="$2" 'BEGIN{ if (t>0) printf "%.0f", u*100/t; else print 0 }'; }

mem_pct=$(to_pct "$mem_used" "$mem_total")
mem_used_gb=$(to_gb "$mem_used")
mem_total_gb=$(to_gb "$mem_total")
buffcache_gb=$(to_gb "$mem_buffcache")

swap_label="Swap"
if swapon --noheadings --show=NAME 2>/dev/null | grep -q zram; then
	swap_label="Swap (zram)"
fi
swap_pct=$(to_pct "$swap_used" "$swap_total")
swap_used_gb=$(to_gb "$swap_used")
swap_total_gb=$(to_gb "$swap_total")

# ---------- Temperature (best-effort, varies per machine/sensor chip) ----------

sensors_json=$(sensors -j 2>/dev/null || echo '{}')

cpu_temp=$(jq -r '
	(.["coretemp-isa-0000"]["Package id 0"].temp1_input // empty),
	(.["k10temp-pci-00c3"].Tctl.temp1_input // empty)
' <<<"$sensors_json" 2>/dev/null | head -1)

nvme_temp=$(jq -r '
	to_entries[] | select(.key | startswith("nvme")) | .value.Composite.temp1_input? // empty
' <<<"$sensors_json" 2>/dev/null | head -1)

fmt_temp() {
	if [[ -n "${1:-}" ]]; then
		awk -v t="$1" 'BEGIN{printf "%.0f°C", t}'
	else
		echo "N/A"
	fi
}
cpu_temp_fmt=$(fmt_temp "$cpu_temp")
nvme_temp_fmt=$(fmt_temp "$nvme_temp")

# ---------- Bar text (view 0 = percentages, view 1 = freq/GB detail) ----------

if [[ "$view" == "0" ]]; then
	text="CPU:${cpu_usage_total}%;RAM:${mem_pct}%"
else
	text="CPU:${avg_freq_ghz}GHz/${max_freq_ghz}GHz;RAM:${mem_used_gb}/${mem_total_gb}GB"
fi

# ---------- Tooltip: per-core, full memory, temperature ----------

tooltip="CPU per core:"
for i in "${!core_usage[@]}"; do
	tooltip+=$(printf "\n Core %d: %sGHz  %s%%" "$i" "${core_freq_ghz[$i]}" "${core_usage[$i]}")
done

tooltip+=$(printf "\n\nMemory:\n %-13s%sGB / %sGB  (%s%%)" "RAM:" "$mem_used_gb" "$mem_total_gb" "$mem_pct")
if (( swap_total > 0 )); then
	tooltip+=$(printf "\n %-13s%sGB / %sGB  (%s%%)" "${swap_label}:" "$swap_used_gb" "$swap_total_gb" "$swap_pct")
fi
tooltip+=$(printf "\n %-13s%sGB" "Buff/cache:" "$buffcache_gb")

tooltip+=$(printf "\n\nTemperature:\n %-13s%s\n %-13s%s" "CPU package:" "$cpu_temp_fmt" "NVMe:" "$nvme_temp_fmt")

jq -nc --arg text "$text" --arg tooltip "$tooltip" '{text: $text, tooltip: $tooltip}'
