#!/usr/bin/env python3
"""Deterministic mock weather CSV generator. No external API is used."""
import csv, json, random
from datetime import datetime, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "raw" / "weather_observations.csv"
STATS = ROOT / "data" / "raw" / "generation_stats.json"
CITIES = ["Moscow", "Saint_Petersburg", "Kazan", "Novosibirsk", "Sochi"]
BASE = {"Moscow": -2, "Saint_Petersburg": 1, "Kazan": -4, "Novosibirsk": -12, "Sochi": 9}
rng = random.Random(42)
rows = []
start = datetime(2025, 1, 1)
for city in CITIES:
    for day in range(30):
        for hour in (0, 6, 12, 18):
            dt = start + timedelta(days=day, hours=hour)
            temp = BASE[city] + 8 * (day / 29) + (hour - 12) * 0.35 + rng.uniform(-3, 3)
            humidity = rng.uniform(35, 95)
            pressure = rng.uniform(985, 1035)
            wind = rng.uniform(0, 15)
            rain = max(0, rng.gauss(1.2, 2.0))
            condition = "Rain" if rain > 2.5 else ("Cloudy" if humidity > 70 else "Clear")
            row = [f"W{len(rows)+1:05d}", city, dt.strftime("%Y-%m-%d %H:%M:%S"),
                   f"{temp:.2f}", f"{humidity:.2f}", f"{pressure:.2f}",
                   f"{wind:.2f}", f"{rain:.2f}", condition]
            # Intentional quality defects for demonstration.
            if len(rows) % 97 == 0: row[3] = ""                 # missing temperature
            if len(rows) % 131 == 0: row[4] = "999"             # invalid humidity
            if len(rows) % 173 == 0: row[6] = "-5"              # invalid wind
            rows.append(row)
# Add exact duplicate records with the same observation_id.
duplicate_count = len(rows[::113])
for row in rows[::113]:
    rows.append(row.copy())
# Add a few records with an unparsable timestamp.
for i in range(3):
    rows.append([f"BAD{i}", "Moscow", "not-a-date", "12", "50", "1000", "3", "0", "Unknown"])
OUT.parent.mkdir(parents=True, exist_ok=True)
with OUT.open("w", newline="", encoding="utf-8") as f:
    csv.writer(f, lineterminator="\n").writerows(rows)
STATS.write_text(json.dumps({"rows_written": len(rows), "cities": CITIES,
                             "period": "2025-01-01..2025-01-30",
                             "expected_regular_observations": 5*30*4,
                             "intentional_duplicates": duplicate_count,
                             "invalid_timestamp_rows": 3}, ensure_ascii=False, indent=2), encoding="utf-8")
print("=== GENERATOR REPORT ===")
print(f"CSV: {OUT}")
print(f"Rows written (including duplicates/invalid): {len(rows)}")
print("Cities:", ", ".join(CITIES))
print("Period: 2025-01-01 .. 2025-01-30")
print("Sample:")
for r in rows[:5]: print(" | ".join(r))
print("========================")
