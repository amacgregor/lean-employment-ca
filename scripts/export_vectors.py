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

    dates = ["2024-01-01", "2024-03-31", "2024-04-01", "2024-06-01", "2024-09-03", "2024-10-01", "2024-12-31", "2025-04-01", "2025-05-01",
             "2025-06-01", "2025-08-31", "2025-09-01", "2025-10-01", "2026-03-31", "2026-04-01", "2026-05-01",
             "2026-06-01", "2026-08-31", "2026-09-01", "2026-10-01", "2026-12-31", "2027-03-31", "2027-04-01",
             "2027-05-31", "2027-09-30", "2027-12-31"]
    cases = [{"place": p, "date": d} for p in PLACES for d in dates]
    for p in PLACES:
        for k in rules["places"][p]["minimumWage"]["special"]:
            cases += [{"place": p, "date": d, "kind": k} for d in dates]
    write("minimum-wage", cases)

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
    # Time that counts as worked but wasn't is never paid as overtime, even when it fills the week.
    cases.append({"place": "QC", "minutes": [0, 0, 0, 0, 0, 480], "rate": 2000, "holidayMinutes": 2700})
    cases.append({"place": "QC", "minutes": [480], "rate": 2000, "holidayMinutes": 5000})
    cases.append({"place": "QC", "minutes": [0], "rate": 2000, "holidays": 6})
    cases.append({"place": "CA", "minutes": [480], "rate": 2000, "holidays": 7})
    cases.append({"place": "NB", "minutes": [600] * 5, "rate": 2000, "holidays": 1, "date": "2026-12-01"})
    for w in weeks[:8]:
        for g in ["ambulance", "irrigation", "trucking", "taxi", "roadConstruction"]:
            cases.append({"place": "AB", "minutes": w, "rate": 2000, "group": g})
        for g in ["geophysical", "logging", "oilwell", "surveying", "fieldCatering", "roadMaintenance", "caregiver"]:
            cases.append({"place": "AB", "minutes": w * 4, "rate": 2000, "group": g})
        for g in ["logging", "oilwell"]:
            cases.append({"place": "AB", "minutes": w, "rate": 2000, "group": g, "shortMonth": True})
        cases.append({"place": "NB", "minutes": w, "rate": 2500, "group": "crownRoadWork", "minimumWage": 2062})
        for g in ["longHaulTruck", "shortHaulTruck", "interiorLogger", "silviculture"]:
            cases.append({"place": "BC", "minutes": [x + 240 for x in w], "rate": 3000, "group": g})
        for g in ["taxi", "brandInspector"]:
            cases.append({"place": "BC", "minutes": [x + 240 for x in w + w], "rate": 3000, "group": g})
        for g in ["buildingConstruction", "heavyConstruction", "heavyConstructionWinnipegWinter", "landscaping"]:
            cases.append({"place": "MB", "minutes": [x + 120 for x in w], "rate": 3000, "group": g})
        cases.append({"place": "MB", "minutes": w, "rate": 3000, "group": "landscaping", "holidays": 1})
        for g in ["shipTwelveHours", "shipEightHours"]:
            cases.append({"place": "CA", "minutes": [x + 240 for x in w], "rate": 3000, "group": g})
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
        for g in ["newspaper", "hogOperation", "highwayConstruction"]:
            cases.append({"place": "SK", "minutes": w + w, "rate": 2000, "group": g})
            cases.append({"place": "SK", "minutes": w + w, "rate": 2000, "group": g, "holidays": 1})
        for p in ["NU", "NT", "YT"]:
            cases.append({"place": p, "minutes": w, "rate": 2000, "holidays": 1, "dayOffMinutes": 300})
        cases.append({"place": "QC", "minutes": w, "rate": 2000, "holidayMinutes": 960})
    cases.append({"place": "NS", "minutes": [720] * 5 + [0, 0] + [600] * 5, "rate": 2000, "group": "construction"})
    write("overtime", cases)

    cases = []
    for p in ["NS", "PE", "CA", "ON", "QC", "YT"]:
        for ws in [[3600, 3600, 2160, 2160], [3600, 3600, 2400, 2400], [2880, 2880], [3000, 2400, 3000], [0, 0], [2640, 2640, 2640, 2700]]:
            for rate in [1775, 2000]:
                cases.append({"place": p, "minutes": ws, "rate": rate})
    cases.append({"place": "CA", "minutes": [3000, 2400], "rate": 2000, "holidays": 1})
    cases.append({"place": "CA", "minutes": [480, 0], "rate": 2000, "holidays": 11})
    cases.append({"place": "QC", "minutes": [3000, 3540, 2940, 0, 3000, 3300, 3420, 0], "rate": 2000, "authorized": True})
    cases.append({"place": "ON", "minutes": [3240, 2160], "rate": 2500})
    cases.append({"place": "YT", "minutes": [2880, 2040], "rate": 2000})
    cases.append({"place": "SK", "minutes": [3000, 2100, 2400], "rate": 3000, "group": "oilTruck"})
    cases.append({"place": "BC", "minutes": [3600, 3600, 1800, 1200], "rate": 2500, "group": "finFishLiveIn"})
    cases.append({"place": "BC", "minutes": [3000], "rate": 2500, "group": "finFishLiveIn"})
    cases.append({"place": "SK", "minutes": [3000, 2100, 2400], "rate": 3000, "group": "oilTruck", "holidays": 1})
    cases.append({"place": "SK", "minutes": [2400] * 26 + [3000] * 26, "rate": 3000, "group": "oilTruck"})
    cases.append({"place": "YT", "minutes": [2880, 2160], "rate": 2000})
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

    services = [(0, 0, 20), (0, 1, 0), (0, 2, 29), (0, 3, 0), (0, 3, 1), (0, 6, 0), (0, 11, 31), (1, 0, 0), (1, 0, 1), (2, 0, 0),
                (2, 11, 0), (3, 0, 0), (3, 0, 1), (4, 6, 0), (5, 0, 0), (5, 0, 1), (6, 0, 0), (7, 9, 14), (8, 0, 0), (8, 0, 1),
                (10, 0, 0), (10, 0, 1), (14, 11, 0), (15, 0, 0), (30, 0, 0)]
    cases = []
    for p in PLACES:
        for y, m, d in services:
            c = {"place": p, "years": y, "months": m, "days": d}
            if y == 0:
                for n in [29, 30, 90, 91, 92]:
                    if (m, d, n) in [(0, 20, 29), (1, 0, 30), (2, 29, 90), (3, 0, 91), (3, 1, 92), (6, 0, 92), (11, 31, 92)]:
                        c["serviceDays"] = n
                cases.append({"place": p, "years": y, "months": m, "days": d})
            cases += [c, {**c, "weekWage": 80000}, {**c, "weekWage": 53846, "noticeGiven": 1},
                      {**c, "weekWages": [80000, 60000, 0, 70001, 80000, 80000, 40000, 80000]},
                      {**c, "weekWages": [18000] * 10}]
    write("termination", cases)

    cases = []
    for y, m, d in services:
        cases.append({"place": "CA", "years": y, "months": m, "days": d, "dayWage": 20000})
        for payroll in [True, False]:
            cases.append({"place": "ON", "years": y, "months": m, "days": d, "weekWage": 100000, "payroll": payroll})
            cases.append({"place": "ON", "years": y, "months": m, "weekWage": 64358, "payroll": payroll})
    write("severance", cases)

    cases = []
    for p in PLACES:
        for n in [0, 9, 10, 11, 24, 25, 49, 50, 99, 100, 101, 199, 200, 299, 300, 301, 499, 500, 2000]:
            cases += [{"place": p, "employees": n}, {"place": p, "employees": n, "workforce": 4 * n},
                      {"place": p, "employees": n, "workforce": 4 * n + 1}]
    write("group-termination", cases)

    # Records of employment: more and fewer pay periods than each maximum, with and without payments.
    cases = []
    for t, most in [("weekly", 53), ("biweekly", 27), ("semimonthly", 25), ("monthly", 13), ("thirteen", 14)]:
        for n in [1, 6, 7, 8, 12, 13, 14, 15, 24, 25, 26, 27, 28, 52, 53, 54, 60]:
            periods = [{"minutes": 2250 + 7 * i, "earnings": 100000 + 111 * i} for i in range(n)]
            periods[n // 2] = {"minutes": 0, "earnings": 0}
            for paper in [False, True]:
                c = {"payPeriod": t, "periods": periods, **({"paper": True} if paper else {})}
                cases += [c,
                          {**c, "payments": [{"kind": "vacationOnSeparation", "amount": 245000},
                                             {"kind": "retiringAllowance", "amount": 900000}]},
                          {**c, "payments": [{"kind": "holidayAfterReturn", "amount": 7500, "minutes": 420},
                                             {"kind": "holidayAfterFinal", "amount": 7500},
                                             {"kind": "accumulatedOvertime", "amount": 31234, "minutes": 615}]},
                          {**c, "payments": [{"kind": "adjustment", "amount": 36000, "period": n},
                                             {"kind": "bonus", "amount": 50000},
                                             {"kind": "sickCredits", "amount": 12345, "period": (n + 1) // 2},
                                             {"kind": "premium", "amount": 999, "period": 1},
                                             {"kind": "payInLieu", "amount": 200000}]}]
    write("roe", cases)

    # Pay periods: the parts are requests of the other modes, without place.
    cases = []
    week_a = {"minutes": [480, 540, 480, 600, 480, 240], "rate": 2000}
    week_b = {"minutes": [480, 480, 480, 480], "rate": 2000, "holidays": 1}
    low = {"minutes": [480] * 5, "rate": 1200}
    holiday = {"wages": 320000, "days": 20, "rate": 2000, "minutes": 240}
    report = {"rate": 2000, "minutes": 60}
    for p in PLACES:
        top = {"place": p, "date": "2026-12-01"}
        cases += [
            {**top, "weeks": [week_a]},
            {**top, "weeks": [week_a, week_a]},
            {**top, "weeks": [week_a, week_b], "holidays": [{"wages": 320000, "days": 20}]},
            {**top, "weeks": [week_a, week_b], "holidays": [holiday]},
            {**top, "weeks": [week_a], "reporting": [report]},
            {**top, "weeks": [week_a], "reporting": [report, {**report, "minutes": 240, "scheduled": 480}]},
            {**top, "weeks": [week_a, week_a], "vacation": {"years": 6, "wages": 216000}},
            {**top, "weeks": [week_a, week_b], "holidays": [holiday], "reporting": [report],
             "vacation": {"years": 1, "wages": 200000}},
            {**top, "weeks": [low]},
            {"place": p, "minimumWage": 1800, "weeks": [week_a, {**week_a, "minimumWage": 2100}]},
            {"place": p, "holidays": [{"wages": 320000, "days": 20}, {"normal": 16000}]},
            {"place": p, "vacation": {"years": 10, "wages": 5200000}},
            {**top, "weeks": [week_a, week_a], "vacation": {"years": 2}},
            {**top, "weeks": [week_a, week_b], "holidays": [{"wages": 320000, "days": 20}], "vacation": {"years": 6}},
            {**top, "weeks": [week_a, week_b], "holidays": [holiday], "vacation": {"years": 2}},
            {**top, "weeks": [week_a], "reporting": [report], "vacation": {"years": 2}},
            {**top, "weeks": [{"minutes": [480] * 5, "rate": 2000}], "vacation": {"years": 2}},
            {"place": p, "weeks": [week_a]},
        ]
    write("pay-period", cases)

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
