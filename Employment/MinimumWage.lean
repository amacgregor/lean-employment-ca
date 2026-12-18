import Employment.Basic

/-!
# The general minimum wage

Only rates that we found with their dates. Other dates are refused, and not guessed. Each place has
the rates with the first day of each, and the last day for which the last one is known. Most change by
a formula on a fixed day in 2027.

`docs/sources.md` has the source of each rate. Some rest on law firms' summaries.
Special rates, such as for students, aren't here.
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
  | .NU => ⟨[(20240101, some 1900), (20250901, some 1975)], 20260831⟩
  | .ON => ⟨[(20240101, some 1655), (20241001, some 1720), (20251001, some 1760), (20261001, some 1795)], 20270930⟩
  | .PE => ⟨[(20240101, some 1500), (20240401, some 1540), (20241001, some 1600), (20251001, some 1650),
      (20260401, some 1700), (20261001, some 1730), (20270401, some 1760)], 20270930⟩
  | .QC => ⟨[(20240501, some 1575), (20250501, some 1610), (20260501, some 1660)], 20270430⟩
  | .SK => ⟨[(20240101, some 1400), (20241001, some 1500), (20251001, some 1535), (20261001, some 1570)], 20270930⟩
  | .YT => ⟨[(20240101, some 1677), (20240401, some 1759), (20250401, some 1794), (20260401, some 1851)], 20270331⟩

def rate (p : Place) (date : Nat) : Option Int :=
  if (row p).last < date then none
  else ((row p).rates.filter (·.1 ≤ date)).getLast?.bind (·.2)

/-- Nunavut's formula: the average of the changes in hourly wages and prices. -/
def nunavut (wages1 wages2 prices1 prices2 previous : Int) : Int :=
  max previous (roundDiv (previous * (wages1 * prices2 + prices1 * wages2)) (2 * wages2 * prices2))

/-- The government's report gives these figures for September 2025. -/
example : nunavut 3966 3730 1441 1419 1900 = 1975 := by decide

/-- Rates are in order, and never go down. -/
theorem increasing : places.all (fun (_, p) =>
    let xs := (row p).rates
    (xs.zip xs.tail).all (fun (a, b) => a.1 < b.1 && decide (a.2.getD 0 ≤ b.2.getD 10000))) = true := by decide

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
