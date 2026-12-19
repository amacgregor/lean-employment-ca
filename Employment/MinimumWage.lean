import Employment.Basic

/-!
# The general minimum wage

Only rates that we found with their dates. Other dates are refused, and not guessed. Each place has
the rates with the first day of each, and the last day for which the last one is known. Most change by
a formula on a fixed day in 2027.

`docs/sources.md` has the source of each rate. Some rest on law firms' summaries.
`special` has the special rates that we read, such as for students.
-/

namespace Employment.MinimumWage

/-- Dates are `yyyymmdd`. `none` starts a gap. -/
structure Row where
  rates : List (Nat × Option Int)
  last : Nat

def row : Place → Row
  | .CA => ⟨[(20240101, some 1665), (20240401, some 1730), (20250401, some 1775), (20260401, some 1815)], 20270331⟩
  -- Alberta has no yearly change, and none was announced on December 17, 2026.
  | .AB => ⟨[(20240101, some 1500)], 20271231⟩
  | .BC => ⟨[(20240101, some 1675), (20240601, some 1740), (20250601, some 1785), (20260601, some 1825)], 20270531⟩
  | .MB => ⟨[(20240101, some 1530), (20241001, some 1580), (20251001, some 1600), (20261001, some 1640)], 20270930⟩
  | .NB => ⟨[(20240101, some 1475), (20240401, some 1530), (20250401, some 1565), (20260401, some 1590)], 20270331⟩
  | .NL => ⟨[(20240101, some 1500), (20240401, some 1560), (20250401, some 1600), (20260401, some 1635)], 20270331⟩
  | .NS => ⟨[(20240101, some 1500), (20240401, some 1520), (20250401, some 1570), (20251001, some 1650), (20260401, some 1675), (20261001, some 1700)], 20270331⟩
  | .NT => ⟨[(20240101, some 1605), (20240901, some 1670), (20250901, some 1695), (20260901, some 1720)], 20270831⟩
  | .NU => ⟨[(20240101, some 1900), (20250901, some 1975), (20260901, some 2017)], 20270831⟩
  | .ON => ⟨[(20240101, some 1655), (20241001, some 1720), (20251001, some 1760), (20261001, some 1795)], 20270930⟩
  | .PE => ⟨[(20240101, some 1500), (20240401, some 1540), (20241001, some 1600), (20251001, some 1650),
      (20260401, some 1700), (20261001, some 1730), (20270401, some 1760)], 20270930⟩
  | .QC => ⟨[(20240101, some 1525), (20240501, some 1575), (20250501, some 1610), (20260501, some 1660)], 20270430⟩
  | .SK => ⟨[(20240101, some 1400), (20241001, some 1500), (20251001, some 1535), (20261001, some 1570)], 20270930⟩
  | .YT => ⟨[(20240101, some 1677), (20240401, some 1759), (20250401, some 1794), (20260401, some 1851)], 20270331⟩

def Row.at (r : Row) (date : Nat) : Option Int :=
  if r.last < date then none
  else (r.rates.filter (·.1 ≤ date)).getLast?.bind (·.2)

def rate (p : Place) (date : Nat) : Option Int := (row p).at date

/-- The special minimum wages that we read: the name, what the rate is for, and the rates. The rules
don't decide who gets one. Alberta, section 9 of the Regulation: a student under 18, for the first 28
hours of a week or in a school break; some salespersons, by the week; a domestic employee who lives in
the home, by the month. Ontario, section 23.1 of the Act and the government's page: a student under 18
who works 28 hours a week or less, or in a school holiday; a homeworker; a hunting, fishing or
wilderness guide, for a day of under five hours in a row, and for a day of five hours or more. Quebec,
sections 4 and 4.1 of the Regulation: an employee who receives tips, and pickers of raspberries and
strawberries, by the kilogram. -/
def yearly (a b c d : Int) : Row :=
  ⟨[(20240101, some a), (20240601, some b), (20250601, some c), (20260601, some d)], 20270531⟩

/-- British Columbia's piece rates for crops picked by hand change on December 31. -/
def crop (a b c : Int) : Row := ⟨[(20240101, some a), (20241231, some b), (20251231, some c)], 20261230⟩

def special : Place → List (String × String × Row)
  -- British Columbia, sections 16 to 18.2 of the Regulation. A resident caretaker of 9 to 60 suites has
  -- `residentCaretakerBase` and `residentCaretakerSuite` for each suite. The rates for crops have the
  -- vacation pay in them, but not the rate for daffodils. A rate by weight is for 1000 kilograms, and the
  -- rate for daffodils is for 1000 bunches, so that it is a whole number of cents.
  | .BC => [("liveInHomeSupport", "day", yearly 12473 12962 13305 13588),
            ("liveInCampLeader", "day", yearly 13369 13893 14261 14564),
            ("residentCaretakerBase", "month", yearly 100253 104180 106936 109210),
            ("residentCaretakerSuite", "suite", yearly 4017 4174 4284 4375),
            ("residentCaretakerLarge", "month", yearly 341485 354863 364251 371996),
            ("delivery", "hour", ⟨[(20240903, some 2088), (20250601, some 2143), (20260601, some 2189)], 20270531⟩),
            ("apples", "bin", crop 2314 2405 2469), ("apricots", "halfBin", crop 2663 2767 2840),
            ("beans", "tonne", crop 69900 72600 74500), ("blueberries", "tonne", crop 118400 123000 126300),
            ("brusselsSprouts", "tonne", crop 48700 50600 51900), ("cherries", "tonne", crop 67200 69800 71600),
            ("grapes", "halfBin", crop 2460 2556 2624), ("mushrooms", "tonne", crop 70300 73100 75000),
            ("peaches", "halfBin", crop 2460 2556 2624), ("pears", "bin", crop 2606 2708 2780),
            ("peas", "tonne", crop 87300 90700 93100), ("prunePlums", "halfBin", crop 2606 2708 2780),
            ("raspberries", "tonne", crop 106500 110700 113600), ("strawberries", "tonne", crop 102700 106700 109500),
            ("daffodils", "thousandBunches", crop 18600 19300 19800)]
  | .AB => [("student", "hour", ⟨[(20240101, some 1300)], 20271231⟩),
            ("salesperson", "week", ⟨[(20240101, some 59800)], 20271231⟩),
            ("liveInDomestic", "month", ⟨[(20240101, some 284800)], 20271231⟩)]
  | .ON => [("student", "hour", ⟨[(20240101, some 1560), (20241001, some 1620), (20251001, some 1660), (20261001, some 1690)], 20270930⟩),
            ("homeworker", "hour", ⟨[(20240101, some 1820), (20241001, some 1890), (20251001, some 1935), (20261001, some 1970)], 20270930⟩),
            ("guideUnderFiveHours", "day", ⟨[(20240101, some 8285), (20241001, some 8600), (20251001, some 8805), (20261001, some 8975)], 20270930⟩),
            ("guideFiveHours", "day", ⟨[(20240101, some 16575), (20241001, some 17205), (20251001, some 17615), (20261001, some 17950)], 20270930⟩)]
  | .QC => [("tips", "hour", ⟨[(20240101, some 1220), (20240501, some 1260), (20250501, some 1290), (20260501, some 1330)], 20270430⟩),
            ("raspberries", "kilogram", ⟨[(20240101, some 453), (20240501, some 468), (20250501, some 478), (20260501, some 493)], 20270430⟩),
            ("strawberries", "kilogram", ⟨[(20240101, some 121), (20240501, some 125), (20250501, some 128), (20260501, some 132)], 20270430⟩)]
  -- New Brunswick, Regulation 2019-3: counsellors and program staff of a residential summer camp, by the
  -- week: 44 times the minimum wage.
  | .NB => [("summerCamp", "week", ⟨[(20240101, some 64900), (20240401, some 67320), (20250401, some 68860), (20260401, some 69960)], 20270331⟩)]
  -- Nova Scotia, the Minimum Wage Order (Logging and Forest Operations), section 5: workers with no fixed
  -- week, such as camp guardians and cooks, by the month.
  | .NS => [("loggingOtherWorker", "month", ⟨[(20240101, some 294900), (20240401, some 298830), (20250401, some 308660),
      (20251001, some 324390), (20260401, some 329305), (20261001, some 334220)], 20270331⟩)]
  | _ => []

/-- Nunavut's formula: the average of the changes in hourly wages and prices. -/
def nunavut (wages1 wages2 prices1 prices2 previous : Int) : Int :=
  max previous (roundDiv (previous * (wages1 * prices2 + prices1 * wages2)) (2 * wages2 * prices2))

/-- The government's report gives these figures for September 2025. -/
example : nunavut 3966 3730 1441 1419 1900 = 1975 := by decide

/-- Rates are in order, and never go down. -/
theorem increasing : places.all (fun (_, p) =>
    let xs := (row p).rates
    (xs.zip xs.tail).all (fun (a, b) => a.1 < b.1 && decide (a.2.getD 0 ≤ b.2.getD 10000))) = true := by decide

/-- New Brunswick's weekly rate for a summer camp is 44 times the hourly rate of the same day. -/
example : ((special .NB).all fun (_, _, r) => r.rates.all fun (d, x) => x == (rate .NB d).map (44 * ·)) = true := by decide

/-- The special rates are in order too, and never go down. -/
theorem special_increasing : places.all (fun (_, p) => (special p).all fun (_, _, r) =>
    (r.rates.zip r.rates.tail).all (fun (a, b) => a.1 < b.1 && decide (a.2.getD 0 ≤ b.2.getD 100000000))) = true := by decide

/-! ## Pay for reporting to work -/

/-- The fewest minutes that an employee is paid for after reporting to work, and whether that is at the
minimum wage and not the employee's own. `scheduled` is the length of the shift. In Newfoundland and Labrador the time worked is paid at the
employee's rate and the rest of the three hours at the minimum wage. -/
def reporting : Place → Int → Option (Int × Bool)
  | .CA, _ | .PE, _ | .QC, _ | .SK, _ => some (180, false)
  | .BC, s => some (if 480 < s then 240 else 120, false)
  | .MB, s | .ON, s => some (min s 180, false)
  | .NL, s => some (if s < 180 then 0 else 180, true)
  | .YT, _ => some (120, false)
  | .AB, _ | .NB, _ | .NS, _ => some (180, true)
  | .NT, _ | .NU, _ => some (240, false)

end Employment.MinimumWage
