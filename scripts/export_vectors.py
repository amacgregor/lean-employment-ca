#!/usr/bin/env python3
"""Writes vectors/*.jsonl: requests with the results that the oracle gives. Run `lake build` first."""
import itertools, json, pathlib, subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
ORACLE = ROOT / ".lake/build/bin/oracle"
PLACES = ["CA", "AB", "BC", "MB", "NB", "NL", "NS", "NT", "NU", "ON", "PE", "QC", "SK", "YT"]


def run(mode, requests):
    text = "".join(json.dumps(r) + "\n" for r in requests)
    out = subprocess.run([ORACLE, mode], input=text, capture_output=True, text=True, check=True).stdout
    results = [json.loads(line) for line in out.splitlines()]
    assert len(results) == len(requests)
    return results


def write(mode, requests):
    kept = 0
    with open(ROOT / "vectors" / f"{mode}.jsonl", "w") as f:
        for request, result in zip(requests, run(mode, requests)):
            if "error" not in result:
                f.write(json.dumps({"request": request, "result": result}, sort_keys=True) + "\n")
                kept += 1
    print(f"{mode}: {kept} of {len(requests)}")


def main():
    rules = json.loads(subprocess.run([ORACLE, "rules"], capture_output=True, text=True, check=True).stdout)
    (ROOT / "vectors" / "rules.json").write_text(json.dumps(rules, indent=1, sort_keys=True) + "\n")

    dates = ["2024-01-01", "2024-03-31", "2024-04-01", "2024-06-01", "2024-10-01", "2025-04-01", "2025-05-01",
             "2025-06-01", "2025-08-31", "2025-09-01", "2025-10-01", "2026-03-31", "2026-04-01", "2026-05-01",
             "2026-06-01", "2026-08-31", "2026-09-01", "2026-10-01", "2026-12-31", "2027-03-31", "2027-04-01",
             "2027-05-31", "2027-09-30", "2027-12-31"]
    write("minimum-wage", [{"place": p, "date": d} for p in PLACES for d in dates])

    weeks = [[480] * 5, [540] * 5, [480] * 6, [600, 360, 600, 360, 600], [420, 360, 480, 420, 420, 480],
             [480, 600, 360, 780], [360, 600, 240, 840, 480, 480, 240], [660, 660, 600, 720, 600, 420],
             [240, 480, 600, 480, 480, 480], [721, 1], [1440] * 7, [0], [528] * 5, [576] * 5, [481, 479, 480, 480, 480],
             [540, 540, 600, 600], [485] * 6]
    cases = []
    for p, w, rate in itertools.product(PLACES, weeks, [1775, 2000, 3333]):
        cases.append({"place": p, "minutes": w, "rate": rate, "minimumWage": 1700})
    for p, w in itertools.product(PLACES, weeks[:8] + weeks[15:]):
        cases.append({"place": p, "minutes": w, "rate": 1775, "holidays": 1, "date": "2026-12-01"})
    cases.append({"place": "QC", "minutes": [540] * 4, "rate": 2000, "holidays": 1, "holidayMinutes": 360})
    cases.append({"place": "CA", "minutes": [600] * 3, "rate": 2000, "holidays": 2})
    cases.append({"place": "MB", "minutes": [540] * 4, "rate": 2000, "holidays": 1, "holidayMinutes": 360})
    cases.append({"place": "NB", "minutes": [600] * 5, "rate": 2000, "holidays": 1, "date": "2026-12-01"})
    for w in weeks[:8]:
        for g in ["ambulance", "irrigation", "trucking", "taxi", "roadConstruction"]:
            cases.append({"place": "AB", "minutes": w, "rate": 2000, "group": g})
        for g in ["geophysical", "logging", "oilwell", "surveying", "fieldCatering", "roadMaintenance"]:
            cases.append({"place": "AB", "minutes": w * 4, "rate": 2000, "group": g})
        for g in ["cityDriver", "highwayDriver"]:
            cases.append({"place": "CA", "minutes": w, "rate": 3000, "group": g})
            cases.append({"place": "CA", "minutes": w, "rate": 3000, "group": g, "holidays": 1})
        for g in ["roads", "roadStructures", "sewerWatermain", "localCartage", "highwayTransport", "seasonalHospitality", "produceProcessing"]:
            cases.append({"place": "ON", "minutes": [x + 180 for x in w], "rate": 2500, "group": g})
        cases.append({"place": "ON", "minutes": [x + 240 for x in w], "rate": 2500, "group": "roads", "carryMinutes": 300})
        for g in ["securityFirm", "forestry", "remote", "security"]:
            cases.append({"place": "QC", "minutes": w, "rate": 2000, "group": g})
        for h in range(1, len(w) + 1):
            cases.append({"place": "BC", "minutes": w, "rate": 2000, "holidayDay": h})
        cases.append({"place": "ON", "minutes": w, "rates": [2000, 2500] * 3 + [2000][: len(w) - 6] if len(w) > 6 else ([2000, 2500] * 4)[: len(w)]})
        cases.append({"place": "NS", "minutes": w, "rate": 1800, "group": "minimumRate", "minimumWage": 1700})
        cases.append({"place": "NS", "minutes": w + w, "rate": 1800, "group": "transport", "minimumWage": 1700})
        cases.append({"place": "NS", "minutes": w + w, "rate": 1800, "group": "construction"})
        cases.append({"place": "SK", "minutes": w, "rate": 2000, "tenHourDays": True})
        for p in ["NU", "NT", "YT"]:
            cases.append({"place": p, "minutes": w, "rate": 2000, "holidays": 1, "dayOffMinutes": 300})
        cases.append({"place": "QC", "minutes": w, "rate": 2000, "holidayMinutes": 960})
    cases.append({"place": "NS", "minutes": [720] * 5 + [0, 0] + [600] * 5, "rate": 2000, "group": "construction"})
    write("overtime", cases)

    cases = []
    for p in ["NS", "PE", "CA", "ON", "QC"]:
        for ws in [[3600, 3600, 2160, 2160], [3600, 3600, 2400, 2400], [2880, 2880], [3000, 2400, 3000], [0, 0], [2640, 2640, 2640, 2700]]:
            for rate in [1775, 2000]:
                cases.append({"place": p, "minutes": ws, "rate": rate})
    cases.append({"place": "CA", "minutes": [3000, 2400], "rate": 2000, "holidays": 1})
    cases.append({"place": "QC", "minutes": [3000, 3540, 2940, 0, 3000, 3300, 3420, 0], "rate": 2000, "authorized": True})
    cases.append({"place": "ON", "minutes": [3240, 2160], "rate": 2500})
    cases.append({"place": "QC", "minutes": [2220, 2820], "rate": 2000})
    plans = [(1, [600, 720, 480, 240], [660, 780, 540, 300]), (1, [600, 600, 600, 600, 0], [600, 600, 600, 720, 240]),
             (1, [600, 600, 600, 600, 0], [600, 600, 600, 600, 300]), (1, [720, 720, 720, 240], [720, 720, 720, 240]),
             (2, [720, 720, 720, 0, 0, 0, 0, 720, 720, 720, 480], [720, 720, 720, 0, 0, 0, 0, 720, 720, 780, 540]),
             (3, [600] * 12 + [0], [600] * 12 + [300]), (2, [480] * 5 + [0, 0] + [480] * 5, [540, 480, 480, 480, 600, 0, 0, 480, 480, 480, 480, 480])]
    for weeks, plan, days in plans:
        for p, field in [("BC", "scheduled"), ("AB", "scheduled"), ("SK", "dayLimits"), ("MB", "dayLimits")]:
            cases.append({"place": p, "weeks": weeks, "days": days, field: plan, "rate": 2000})
    write("averaging", cases)

    cases = []
    for p in PLACES:
        for basis in ["weekly", "biweekly", "semimonthly", "monthly", "yearly", "period"]:  # incentive is below
            for amount, minutes in [(95000, 2640), (75000, 2400), (100000, 2400), (250000, 2400), (250000, 2250),
                                    (80000, 2400), (112000, 2400), (5200000, 2400), (30000, 3000), (2000000, 2400)]:
                cases.append({"place": p, "basis": basis, "amount": amount, "minutes": minutes, "minimumWage": 1570})
    for p in PLACES:
        for rate in [None, 1200, 2200]:
            c = {"place": p, "basis": "incentive", "minimumWage": 1570}
            if rate:
                c["rate"] = rate
            cases.append(c)
    write("regular-rate", cases)

    cases = []
    for p in PLACES:
        for wages, days in [(288000, 20), (239200, 13), (172000, 10), (340000, 19), (204000, 17), (100001, 7), (0, 1)]:
            for extra in [{}, {"rate": 2500, "minutes": 480}, {"rate": 1999, "minutes": 781}, {"absent": True},
                          {"service": 14}, {"service": 90}, {"commission": True}, {"normal": 16000},
                          {"normal": 16000, "rate": 2000, "minutes": 240}, {"regularDay": False},
                          {"regularDay": False, "rate": 2500, "minutes": 480}, {"service": 14, "rate": 2000, "minutes": 300}]:
                cases.append({"place": p, "wages": wages, "days": days, **extra})
    write("holiday", cases)

    write("vacation", [{"place": p, "years": y, "wages": w} for p in PLACES for y in range(0, 17)
                       for w in [2560000, 2800000, 4500000, 3333333]])

    cases = []
    for p, rate, minutes, scheduled in itertools.product(PLACES, [1570, 2000, 4000], [0, 60, 120, 200, 300], [None, 120, 600]):
        c = {"place": p, "rate": rate, "minutes": minutes, "minimumWage": 1675}
        if scheduled:
            c["scheduled"] = scheduled
        cases.append(c)
    write("reporting", cases)


main()
