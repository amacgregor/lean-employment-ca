#!/usr/bin/env python3
"""Checks the oracle against vectors/: every stored result, every refusal, and the governments' examples."""
import json, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ORACLE = ROOT / ".lake/build/bin/oracle"


def run(mode, requests):
    text = "".join(json.dumps(r) + "\n" for r in requests)
    out = subprocess.run([ORACLE, mode], input=text, capture_output=True, text=True, check=True).stdout
    return [json.loads(line) for line in out.splitlines()]


# Figures printed on the governments' pages and fact sheets that docs/sources.md lists.
KNOWN = [
    ("overtime", {"place": "QC", "minutes": [540] * 5, "rate": 2000}, {"pay": 95000}),
    ("overtime", {"place": "QC", "minutes": [480] * 6, "rate": 2800}, {"pay": 145600}),
    ("overtime", {"place": "QC", "minutes": [540, 540, 600, 600], "rate": 1775, "holidays": 1},
     {"regular": 1920, "half": 360, "overtimeRate": 2663, "pay": 72778}),
    ("overtime", {"place": "BC", "minutes": [480, 600, 360, 780], "rate": 2000}, {"half": 360, "double": 60}),
    ("overtime", {"place": "BC", "minutes": [360, 600, 240, 840, 480, 480, 240], "rate": 2000}, {"half": 720, "double": 120}),
    ("overtime", {"place": "AB", "minutes": [660, 660, 600, 720, 600, 420], "rate": 2000}, {"half": 1020}),
    ("overtime", {"place": "MB", "minutes": [420, 360, 480, 420, 420, 480], "rate": 2000}, {"regular": 2400, "half": 180}),
    ("overtime", {"place": "SK", "minutes": [240, 480, 600, 480, 480, 480], "rate": 2000}, {"half": 360}),
    ("overtime", {"place": "NB", "minutes": [2700 // 5] * 5, "rate": 1590, "date": "2026-12-01"}, {"overtimeRate": 2385}),
    ("overtime", {"place": "NS", "minutes": [600] * 5, "rate": 1800, "minimumWage": 1700}, {"overtimeRate": 2700}),
    ("holiday", {"place": "QC", "wages": 288000}, {"holidayPay": 14400}),
    ("holiday", {"place": "QC", "wages": 239200}, {"holidayPay": 11960}),
    ("holiday", {"place": "SK", "wages": 340000}, {"holidayPay": 17000}),
    ("holiday", {"place": "MB", "wages": 120000}, {"holidayPay": 6000}),
    ("holiday", {"place": "AB", "wages": 400000, "days": 20, "rate": 2500, "minutes": 480}, {"total": 50000}),
    ("holiday", {"place": "AB", "wages": 400000, "days": 20, "regularDay": False, "rate": 2500, "minutes": 480}, {"total": 30000}),
    ("holiday", {"place": "NS", "wages": 204000, "days": 17}, {"holidayPay": 12000}),
    ("holiday", {"place": "SK", "wages": 314000, "rate": 1570, "minutes": 180}, {"workedPay": 7065}),
    ("vacation", {"place": "QC", "years": 2, "wages": 2560000}, {"pay": 102400}),
    ("vacation", {"place": "QC", "years": 3, "wages": 4500000}, {"pay": 270000}),
    ("vacation", {"place": "SK", "years": 10, "wages": 2800000}, {"pay": 215385}),
    ("reporting", {"place": "NS", "rate": 2000, "minutes": 60, "minimumWage": 1675}, {"pay": 5025}),
    ("reporting", {"place": "SK", "rate": 1570, "minutes": 60}, {"pay": 4710}),
    ("reporting", {"place": "SK", "rate": 2000, "minutes": 60}, {"pay": 6000}),
    ("minimum-wage", {"place": "NU", "date": "2025-12-31"}, {"rate": 1975}),
    ("overtime", {"place": "ON", "minutes": [480, 720, 540, 480, 480, 480], "rate": 2500}, {"pay": 143750}),
    ("overtime", {"place": "YT", "minutes": [480, 480, 240, 480, 480], "rate": 2000, "holidays": 1}, {"regular": 1920, "half": 240, "pay": 76000}),
    ("holiday", {"place": "ON", "wages": 149760}, {"holidayPay": 7488}),
    ("holiday", {"place": "ON", "wages": 320000, "rate": 2000, "minutes": 480}, {"total": 40000}),
    ("holiday", {"place": "YT", "wages": 106000}, {"holidayPay": 10600}),
    ("holiday", {"place": "YT", "normal": 16000, "rate": 2000, "minutes": 480}, {"total": 40000}),
    ("vacation", {"place": "ON", "years": 5, "wages": 1600000}, {"pay": 96000}),
    ("reporting", {"place": "ON", "rate": 1795, "minutes": 120}, {"pay": 5385}),
    ("minimum-wage", {"place": "ON", "date": "2026-12-18"}, {"rate": 1795}),
    ("minimum-wage", {"place": "YT", "date": "2026-03-31"}, {"rate": 1794}),
    ("minimum-wage", {"place": "NT", "date": "2026-12-18"}, {"rate": 1720}),
    ("regular-rate", {"place": "ON", "basis": "weekly", "amount": 95000, "minutes": 2640}, {"rate": 2159}),
    ("regular-rate", {"place": "ON", "basis": "weekly", "amount": 75000, "minutes": 2400}, {"rate": 1875}),
    ("regular-rate", {"place": "YT", "basis": "monthly", "amount": 250000, "minutes": 2400}, {"rate": 1442}),
    ("regular-rate", {"place": "SK", "basis": "monthly", "amount": 250000, "minutes": 2250}, {"rate": 1538}),
    ("regular-rate", {"place": "MB", "basis": "weekly", "amount": 80000, "minutes": 2400}, {"rate": 2000}),
    ("regular-rate", {"place": "QC", "basis": "weekly", "amount": 112000, "minutes": 2400}, {"rate": 2800}),
    ("overtime", {"place": "ON", "minutes": [720, 540, 480, 480, 480], "rate": 2000, "holidays": 1}, {"pay": 91000}),
    ("overtime", {"place": "ON", "minutes": [540] * 5, "rate": 2500, "holidays": 1}, {"half": 60}),
    ("overtime", {"place": "ON", "minutes": [600] * 5, "rate": 1875}, {"overtimeRate": 2813, "pay": 99378}),
    ("overtime", {"place": "YT", "minutes": [480, 600, 600, 480, 480, 600, 300], "rate": 2000}, {"regular": 2400, "half": 1140}),
    ("overtime", {"place": "NS", "minutes": [720] * 5 + [0, 0] + [600] * 5, "rate": 2000, "group": "construction"}, {"half": 0}),
    ("overtime", {"place": "SK", "minutes": [600, 600, 600, 600], "rate": 2000, "tenHourDays": True}, {"half": 0}),
    ("averaging", {"place": "NS", "minutes": [3600, 3600, 2400, 2400], "rate": 2000}, {"half": 480}),
    ("averaging", {"place": "ON", "minutes": [3240, 2160], "rate": 2500}, {"half": 120, "pay": 227500}),
    ("averaging", {"place": "QC", "minutes": [2220, 2820], "rate": 2000}, {"half": 240}),
    ("averaging", {"place": "QC", "minutes": [3000, 3540, 2940, 0, 3000, 3300, 3420, 0], "rate": 2000, "authorized": True}, {"half": 0}),
    ("averaging", {"place": "BC", "weeks": 1, "days": [660, 780, 540, 300], "scheduled": [600, 720, 480, 240], "rate": 2000}, {"half": 120, "double": 60}),
    ("averaging", {"place": "BC", "weeks": 1, "days": [600, 600, 600, 720, 240], "scheduled": [600, 600, 600, 600, 0], "rate": 2000}, {"half": 360}),
    ("averaging", {"place": "BC", "weeks": 3, "days": [600] * 12 + [300], "scheduled": [600] * 12 + [0], "rate": 2000}, {"half": 300}),
    ("averaging", {"place": "SK", "weeks": 1, "days": [720, 720, 720, 240], "dayLimits": [720, 720, 720, 240], "rate": 2000}, {"half": 0}),
    ("overtime", {"place": "BC", "minutes": [480] * 6, "rate": 2000, "holidayDay": 1}, {"half": 960}),
    ("overtime", {"place": "BC", "minutes": [480] * 6, "rate": 2000, "holidayDay": 6}, {"half": 480}),
    ("overtime", {"place": "ON", "minutes": [2640, 120, 120], "rates": [2000, 2000, 2500]}, {"half": 240, "pay": 101500}),
    ("overtime", {"place": "CA", "minutes": [720, 720, 720, 720, 720], "rate": 3000, "group": "highwayDriver"}, {"half": 0}),
    ("overtime", {"place": "CA", "minutes": [720, 720, 720, 720, 720], "rate": 3000, "group": "highwayDriver", "holidays": 1}, {"half": 600}),
    ("overtime", {"place": "CA", "minutes": [540, 540, 540, 540], "rate": 3000, "group": "cityDriver", "holidays": 1}, {"half": 0}),
    ("regular-rate", {"place": "NT", "basis": "incentive", "date": "2026-12-18"}, {"rate": 1720}),
    ("overtime", {"place": "ON", "minutes": [720] * 5, "rate": 2500, "group": "roads", "carryMinutes": 300}, {"half": 0}),
    ("overtime", {"place": "ON", "minutes": [720] * 5, "rate": 2500, "group": "roads"}, {"half": 300}),
    ("minimum-wage", {"place": "CA", "date": "2024-04-01"}, {"rate": 1730}),
    ("minimum-wage", {"place": "CA", "date": "2024-03-31"}, {"rate": 1665}),
    ("minimum-wage", {"place": "SK", "date": "2024-09-30"}, {"rate": 1400}),
    ("minimum-wage", {"place": "SK", "date": "2024-10-01"}, {"rate": 1500}),
    ("minimum-wage", {"place": "NL", "date": "2025-04-01"}, {"rate": 1600}),
    ("minimum-wage", {"place": "NS", "date": "2025-09-30"}, {"rate": 1570}),
    ("minimum-wage", {"place": "NS", "date": "2024-04-01"}, {"rate": 1520}),
    ("minimum-wage", {"place": "NB", "date": "2025-04-01"}, {"rate": 1565}),
    ("minimum-wage", {"place": "NB", "date": "2024-04-01"}, {"rate": 1530}),
    ("minimum-wage", {"place": "NB", "date": "2024-03-31"}, {"rate": 1475}),
    ("minimum-wage", {"place": "NT", "date": "2024-09-01"}, {"rate": 1670}),
    ("minimum-wage", {"place": "NT", "date": "2024-08-31"}, {"rate": 1605}),
    ("minimum-wage", {"place": "QC", "date": "2024-05-01"}, {"rate": 1575}),
    ("minimum-wage", {"place": "YT", "date": "2024-04-01"}, {"rate": 1759}),
    ("minimum-wage", {"place": "YT", "date": "2024-03-31"}, {"rate": 1677}),
    ("vacation", {"place": "YT", "years": 9, "wages": 3000000}, {"weeks": 2, "pay": 120000}),
    ("reporting", {"place": "NL", "rate": 2000, "minutes": 60, "date": "2026-12-01"}, {"pay": 5270}),
    ("reporting", {"place": "AB", "rate": 2000, "minutes": 60, "minimumWage": 1500}, {"pay": 4500}),
    ("minimum-wage", {"place": "PE", "date": "2025-09-30"}, {"rate": 1600}),
    ("minimum-wage", {"place": "PE", "date": "2025-10-01"}, {"rate": 1650}),
    ("minimum-wage", {"place": "PE", "date": "2024-04-01"}, {"rate": 1540}),
]


def main():
    bad = 0
    stored = 0
    for path in sorted((ROOT / "vectors").glob("*.jsonl")):
        lines = [json.loads(line) for line in path.read_text().splitlines()]
        if path.name == "errors.jsonl":
            for line in lines:
                got = run(line["mode"], [line["request"]])[0]
                if got != {"error": line["error"]}:
                    bad += 1
                    print("refusal:", line, got)
            refused = len(lines)
            continue
        results = run(path.stem, [line["request"] for line in lines])
        for line, got in zip(lines, results):
            stored += 1
            if got != line["result"]:
                bad += 1
                print(path.name, line["request"], got)
    for mode, request, want in KNOWN:
        got = run(mode, [request])[0]
        if any(got.get(k) != v for k, v in want.items()):
            bad += 1
            print("known:", mode, request, got)
    print(f"{stored} stored results, {refused} refusals and {len(KNOWN)} published figures: "
          + ("all as expected" if not bad else f"{bad} wrong"))
    sys.exit(1 if bad else 0)


main()
