#!/usr/bin/env python3
# Waybar custom module: батарея с масштабом до charge_control_end_threshold.
# Шкала 0..порог растянута на 0..100%, чтобы в баре было видно не «вечные 80%»,
# а запас до предела (на пороге — 100%). В tooltip — реальный процент.
# Подключён на пороге (порог достигнут, зарядка остановлена) — модуль скрыт.
import glob
import json
import os

SUPPLY = "/sys/class/power_supply"
ICONS = [
    chr(0xF0083),
    chr(0xF007A),
    chr(0xF007B),
    chr(0xF007C),
    chr(0xF007D),
    chr(0xF007E),
    chr(0xF007F),
    chr(0xF0080),
    chr(0xF0081),
    chr(0xF0082),
    chr(0xF0079),
]
CHARGING_ICON = chr(0xF0084)


def read(path, default=None):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read().strip()
    except OSError:
        return default


def num(value):
    try:
        return int(value)
    except (TypeError, ValueError):
        return None


def round_half_up(value):
    return int(value + 0.5)


def main():
    bats = []
    for dev in sorted(glob.glob(f"{SUPPLY}/BAT*")):
        if read(f"{dev}/type") != "Battery":
            continue
        cap = num(read(f"{dev}/capacity"))
        if cap is None:
            continue
        threshold = num(read(f"{dev}/charge_control_end_threshold"))
        if not threshold or threshold <= 0:
            threshold = 100
        capacity_full = num(read(f"{dev}/energy_full")) or num(
            read(f"{dev}/charge_full")
        )
        capacity_now = num(read(f"{dev}/energy_now")) or num(
            read(f"{dev}/charge_now")
        )
        if capacity_full and capacity_now is not None:
            fraction = capacity_now / capacity_full
            weight = capacity_full
        else:
            fraction = cap / 100.0
            weight = 1.0
        bats.append(
            {
                "fraction": fraction,
                "weight": weight,
                "threshold": threshold,
                "status": read(f"{dev}/status", ""),
            }
        )

    if not bats:
        print(json.dumps({"text": ""}))
        return

    total_weight = sum(b["weight"] for b in bats)
    current = sum(b["fraction"] * b["weight"] for b in bats)
    available = sum(b["weight"] * b["threshold"] / 100.0 for b in bats)

    real_pct = round_half_up(current / total_weight * 100)
    scaled_pct = min(100, max(0, round_half_up(current / available * 100)))

    charging = any(b["status"] == "Charging" for b in bats)
    discharging = any(b["status"] == "Discharging" for b in bats)
    ac_online = any(
        read(f"{dev}/online") == "1"
        for dev in glob.glob(f"{SUPPLY}/*")
        if read(f"{dev}/type") != "Battery"
    )
    plugged = ac_online and not charging

    # Достигли порога при подключённом зарядном — скрываем модуль целиком.
    if plugged and scaled_pct >= 99:
        print(json.dumps({"text": ""}))
        return

    thresholds = sorted({b["threshold"] for b in bats})
    limit_text = "/".join(str(t) for t in thresholds)

    classes = []
    if charging:
        classes.append("charging")
        icon = CHARGING_ICON
    else:
        if plugged:
            classes.append("plugged")
        if scaled_pct >= 99:
            pass
        index = round_half_up(scaled_pct / 100.0 * (len(ICONS) - 1))
        icon = ICONS[index]
        if scaled_pct <= 5:
            classes.append("critical")
        elif scaled_pct <= 15:
            classes.append("warning")

    if charging:
        status_text = "заряжается"
    elif discharging:
        status_text = "от батареи"
    elif ac_online:
        status_text = "подключён"
    else:
        status_text = "—"

    tooltip = f"Реальный заряд: {real_pct}%"
    if thresholds != [100]:
        tooltip += f"\nПредел заряда: {limit_text}%"
    tooltip += f"\nСтатус: {status_text}"

    print(
        json.dumps(
            {
                "text": f"{icon} {scaled_pct}%",
                "tooltip": tooltip,
                "class": " ".join(classes),
            },
            ensure_ascii=False,
        )
    )


if __name__ == "__main__":
    main()
