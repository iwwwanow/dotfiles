#!/usr/bin/env python3
# Waybar custom module: батарея с масштабом до charge_control_end_threshold.
# Шкала 0..порог растянута на 0..100%, чтобы в баре было видно не «вечные 80%»,
# а запас до предела (на пороге — 100%). В tooltip — реальный процент, статус
# и прогноз времени (как в штатном battery module). Подключён на пороге
# (порог достигнут, зарядка остановлена) — модуль скрыт.
import glob
import json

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
STATUS_ORDER = ("Charging", "Discharging", "Not charging", "Full", "Unknown")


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


def format_hours(hours):
    hours = abs(hours)
    full_hours = int(hours)
    minutes = int(60 * (hours - full_hours))
    if full_hours == 0 and minutes == 0:
        return ""
    return f"{full_hours} h {minutes} min"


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

        voltage = num(read(f"{dev}/voltage_now")) or num(
            read(f"{dev}/voltage_avg")
        )
        energy_full = num(read(f"{dev}/energy_full"))
        energy_now = num(read(f"{dev}/energy_now"))
        charge_full = num(read(f"{dev}/charge_full"))
        charge_now = num(read(f"{dev}/charge_now"))

        if energy_full and energy_now is not None:
            fraction = energy_now / energy_full
            weight = energy_full
            full_uwh = energy_full
        elif charge_full and charge_now is not None:
            fraction = charge_now / charge_full
            if voltage:
                weight = charge_full * voltage / 1e6
                full_uwh = weight
            else:
                weight = charge_full
                full_uwh = None
        else:
            fraction = cap / 100.0
            weight = 1.0
            full_uwh = None

        power = num(read(f"{dev}/power_now"))
        if power is None:
            current = num(read(f"{dev}/current_now")) or num(
                read(f"{dev}/current_avg")
            )
            if current is not None and voltage:
                power = abs(current) * voltage / 1e6
        power = abs(power) if power is not None else 0

        bats.append(
            {
                "fraction": fraction,
                "weight": weight,
                "threshold": threshold,
                "status": read(f"{dev}/status", "") or "Unknown",
                "power": power,
                "full_uwh": full_uwh,
                "time_to_empty_now": num(read(f"{dev}/time_to_empty_now")),
                "time_to_full_now": num(read(f"{dev}/time_to_full_now")),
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

    statuses = [b["status"] for b in bats]
    status = next((s for s in STATUS_ORDER if s in statuses), statuses[0])

    ac_online = any(
        read(f"{dev}/online") == "1"
        for dev in glob.glob(f"{SUPPLY}/*")
        if read(f"{dev}/type") != "Battery"
    )
    # Как в штатном battery module: адаптер подключён — это Plugged, если не Full.
    if ac_online and status in ("Discharging", "Not charging"):
        status = "Plugged"
    charging = status == "Charging"

    # Достигли порога при подключённом зарядном — скрываем модуль целиком.
    if ac_online and not charging and scaled_pct >= 99:
        print(json.dumps({"text": ""}))
        return

    thresholds = sorted({b["threshold"] for b in bats})
    limit_text = "/".join(str(t) for t in thresholds)

    classes = []
    if charging:
        classes.append("charging")
        icon = CHARGING_ICON
    else:
        if status == "Plugged":
            classes.append("plugged")
        index = round_half_up(scaled_pct / 100.0 * (len(ICONS) - 1))
        icon = ICONS[index]
        if scaled_pct <= 5:
            classes.append("critical")
        elif scaled_pct <= 15:
            classes.append("warning")

    total_power = sum(b["power"] for b in bats)
    total_energy = sum(b["fraction"] * b["weight"] for b in bats)
    forecast = ""
    if status == "Discharging":
        hours = None
        tte = next(
            (
                b["time_to_empty_now"]
                for b in bats
                if b["time_to_empty_now"]
            ),
            None,
        )
        if tte:
            hours = tte / 3600.0
        elif total_power > 0 and all(b["full_uwh"] for b in bats):
            energy_uwh = sum(b["fraction"] * b["full_uwh"] for b in bats)
            hours = energy_uwh / total_power
        if hours:
            text = format_hours(hours)
            if text:
                forecast = f"Empty in {text}"
    elif status == "Charging":
        hours = None
        ttf = next(
            (
                b["time_to_full_now"]
                for b in bats
                if b["time_to_full_now"]
            ),
            None,
        )
        if ttf:
            hours = ttf / 3600.0
        elif total_power > 0 and all(b["full_uwh"] for b in bats):
            energy_uwh = sum(b["fraction"] * b["full_uwh"] for b in bats)
            target_uwh = sum(
                b["full_uwh"] * b["threshold"] / 100.0 for b in bats
            )
            hours = max(0.0, target_uwh - energy_uwh) / total_power
        if hours:
            text = format_hours(hours)
            if text:
                forecast = f"Full in {text}"

    lines = [f"Real charge: {real_pct}%"]
    if thresholds != [100]:
        lines.append(f"Charge limit: {limit_text}%")
    lines.append(f"Status: {status}")
    if forecast:
        lines.append(forecast)
    tooltip = "\n".join(lines)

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
