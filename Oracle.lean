import Lean.Data.Json
import Employment

/-!
# The command-line program

`oracle MODE` reads one JSON request on each line and writes one result. Money is in cents and time
in minutes. Every request has `place`: `CA` (the Canada Labour Code), or the two letters of
a province or territory. A request that can't be answered gives `{"error": "..."}`.

* `minimum-wage`: `date`, as `"2026-12-18"`. Gives `rate`.
* `overtime`: one week. `minutes` worked on each day, in order, and `rate`, the hourly wage.
  `holidays`: how many holidays the week has. Leave out the time worked on them. In Quebec and
  Manitoba, `holidayMinutes` is the normal working time of those days, if not 8 hours each. In Quebec
  it also has the hours of vacation in the week, which count as worked. `group`: a job with its own
  limits, in Nova Scotia (`minimumRate`, `transport`, `construction`; the last two take two weeks of
  days) and Alberta (`ambulance`, `irrigation`, `trucking`, `taxi`, `roadConstruction`).
  `tenHourDays`: `true` in Saskatchewan for a week of four days of 10 hours. `dayOffMinutes`: time
  worked on a day off in a week with a holiday not worked, in the territories. Leave it out of
  `minutes`. `date` or
  `minimumWage`: needed in New Brunswick and Newfoundland and Labrador. Gives the minutes that are
  `regular`, `half` (at 1.5 times) and `double`, the `overtimeRate`, and `pay`. `underMinimum` is
  `true` if `rate` is under the minimum wage.
* `holiday`: one holiday. `wages` and `days`: the wages in the period before it, without overtime, and
  the days worked in it. In Ontario, add the vacation pay that is payable for the period. `normal`: a normal day's pay, for an employee whose hours don't vary.
  `commission`: `true` for the rule for commissions. `service`: what the place counts to qualify. Left out, the employee has enough.
  `absent`: `true` for an absence without reason on the working day before or after. `regularDay`:
  `false` in Alberta if the holiday isn't a day that the employee normally works. `minutes` and `rate`:
  time worked on the holiday. Gives `eligible`, `holidayPay`, `workedPay` and `total`.
* `vacation`: `years` of employment completed, and `wages` of the year. Gives `weeks`, `share` as two
  numbers, and `pay`.
* `reporting`: an employee who reports to work. `rate`, `minutes` worked, `scheduled` minutes (180 if left out),
  and `date` or `minimumWage` where the minimum wage is used. Gives `paidMinutes` and `pay`.
* `averaging`: an agreement to average hours, in Nova Scotia and Prince Edward Island. `minutes`
  worked in each week, and `rate`. Gives `regular`, `half`, `overtimeRate` and `pay`.
* `regular-rate`: the hourly rate of an employee who isn't paid by the hour. `basis`: `weekly`,
  `biweekly`, `semimonthly`, `monthly`, `yearly`, or `period` for piece work and commission. `amount`,
  and `minutes`: the regular working time in a week, or for `period` the time worked in the pay
  period. Gives `rate`.
* `rules`: prints the rates, limits and brackets as JSON.

`minimumWage` is used before `date` if a request has both.
-/

open Lean Employment

def specVersion : String := "0.6.0"

def opt (j : Json) (k : String) : Option Int := (j.getObjVal? k).toOption.bind (·.getInt?.toOption)
def has (j : Json) (k : String) : Bool := (j.getObjVal? k).isOk

/-- Refuses unknown fields, and numbers that are not whole or are negative. -/
def check (j : Json) (numbers others : List String) : Except String Place := do
  let .ok o := j.getObj? | throw "a request must be an object"
  for (k, v) in o.toList do
    if numbers.contains k then
      match v.getInt? with
      | .ok x => if x < 0 then throw s!"{k} must not be negative"
      | .error _ => throw s!"{k} must be a whole number"
    else if !others.contains k && k != "place" then throw s!"unknown field {k}"
  let .ok p := j.getObjVal? "place" | throw "missing field place"
  let some (_, place) := places.find? (toJson ·.1 == p) | throw "unknown place"
  pure place

def need (j : Json) (k : String) : Except String Int :=
  match opt j k with | some v => pure v | none => throw s!"missing field {k}"

def flag (j : Json) (k : String) (dflt : Bool) : Except String Bool :=
  match j.getObjVal? k with
  | .error _ => pure dflt
  | .ok (.bool b) => pure b
  | .ok _ => throw s!"{k} must be true or false"

/-- The days in a month. -/
def daysIn (y m : Nat) : Nat :=
  if m == 2 then (if (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 then 29 else 28)
  else if m == 4 || m == 6 || m == 9 || m == 11 then 30 else 31

def readDate (j : Json) : Except String (Option Nat) :=
  match j.getObjVal? "date" with
  | .error _ => pure none
  | .ok v => do
    let .ok s := v.getStr? | throw "date must be a string"
    match s.splitOn "-" with
    | [ys, ms, ds] =>
      match ys.toNat?, ms.toNat?, ds.toNat? with
      | some y, some m, some d =>
        if ys.length == 4 && ms.length == 2 && ds.length == 2 && 1 ≤ m && m ≤ 12 && 1 ≤ d && d ≤ daysIn y m
        then pure (some (y * 10000 + m * 100 + d)) else throw "date must be like 2026-12-18"
      | _, _, _ => throw "date must be like 2026-12-18"
    | _ => throw "date must be like 2026-12-18"

/-- The minimum wage from `minimumWage` or `date`. -/
def minimum (j : Json) (p : Place) : Except String (Option Int) := do
  if let some m := opt j "minimumWage" then return some m
  let some d ← readDate j | return none
  match MinimumWage.rate p d with
  | some r => pure (some r)
  | none => throw "no minimum wage on file for that date: give minimumWage"

def runMinimum (j : Json) : Except String Json := do
  let p ← check j [] ["date"]
  let some d ← readDate j | throw "missing field date"
  let some r := MinimumWage.rate p d | throw "no minimum wage on file for that date"
  pure (Json.mkObj [("rate", toJson r)])

def runOvertime (j : Json) : Except String Json := do
  let p ← check j ["rate", "holidays", "holidayMinutes", "minimumWage", "dayOffMinutes"]
    ["minutes", "date", "group", "tenHourDays"]
  let (r, weeks) ← match j.getObjVal? "group" with
    | .error _ => pure (Overtime.rule p, 1)
    | .ok g => match (Overtime.groups p).find? (toJson ·.1 == g) with
      | some (_, r, weeks) => pure (r, weeks)
      | none => throw "unknown group for this place"
  let ten ← flag j "tenHourDays" false
  if ten && p != .SK then throw "tenHourDays is for Saskatchewan"
  let r := if ten then { r with day := some 600 } else r
  let .ok ms := j.getObjVal? "minutes" | throw "missing field minutes"
  let .ok ms := ms.getArr? | throw "minutes must be a list"
  if ms.size == 0 || 7 * weeks < ms.size then throw s!"minutes has from 1 to {7 * weeks} days"
  let days ← ms.toList.mapM fun v => match v.getInt? with
    | .ok x => if 0 ≤ x && x ≤ 1440 then pure x else throw "a day has from 0 to 1440 minutes"
    | .error _ => throw "a day has from 0 to 1440 minutes"
  let own ← need j "rate"
  let holidays := (opt j "holidays").getD 0
  if has j "holidayMinutes" && p != .QC && (p != .MB || holidays == 0) then
    throw "holidayMinutes is for Quebec, or a holiday in Manitoba"
  let short ← if holidays == 0 then pure ((opt j "holidayMinutes").getD 0) else match r.holiday with
    | none => throw "we found no rule for a holiday in the week here"
    | some h => pure ((opt j "holidayMinutes").getD (holidays * h))
  let off := (opt j "dayOffMinutes").getD 0
  let offRate ← if !has j "dayOffMinutes" then pure 2 else match Overtime.dayOff p with
    | some n => if holidays == 0 then throw "dayOffMinutes is for a week with a holiday" else pure n
    | none => throw "we found no rule for work on a day off in a week with a holiday here"
  let min ← minimum j p
  if r.minimum && min.isNone then throw "overtime is on the minimum wage here: give date or minimumWage"
  let s := Overtime.split r short days
  let s : Overtime.Split := if offRate == 4 then { s with double := s.double + off } else { s with half := s.half + off }
  let rate := Overtime.rate r own (min.getD 0)
  let total := pay own s.regular + pay rate s.half + pay own s.double 2
  pure (Json.mkObj ([("regular", toJson s.regular), ("half", toJson s.half), ("double", toJson s.double),
    ("overtimeRate", toJson rate), ("pay", toJson total)]
    ++ (if (min.map fun m => decide (own < m)).getD false then [("underMinimum", toJson true)] else [])))

def runAveraging (j : Json) : Except String Json := do
  let p ← check j ["rate"] ["minutes"]
  let some (least, most) := Overtime.averaging p | throw "we found no rule for averaging here"
  let .ok ms := j.getObjVal? "minutes" | throw "missing field minutes"
  let .ok ms := ms.getArr? | throw "minutes must be a list"
  if ms.size < least || most < ms.size then throw s!"minutes has from {least} to {most} weeks"
  let weeks ← ms.toList.mapM fun v => match v.getInt? with
    | .ok x => if 0 ≤ x && x ≤ 10080 then pure x else throw "a week has from 0 to 10080 minutes"
    | .error _ => throw "a week has from 0 to 10080 minutes"
  let own ← need j "rate"
  let r := Overtime.rule p
  let over := Overtime.averaged r.week weeks
  let rate := Overtime.rate r own 0
  pure (Json.mkObj [("regular", toJson (weeks.sum - over)), ("half", toJson over), ("overtimeRate", toJson rate),
    ("pay", toJson (pay own (weeks.sum - over) + pay rate over))])

def runRegularRate (j : Json) : Except String Json := do
  let p ← check j ["amount", "minutes", "minimumWage"] ["basis", "date"]
  let .ok b := j.getObjVal? "basis" | throw "missing field basis"
  let some (_, basis) := RegularRate.bases.find? (toJson ·.1 == b) | throw "unknown basis"
  if !(RegularRate.allowed p).contains basis then throw "we found no rule for this basis here"
  let amount ← need j "amount"
  let minutes ← need j "minutes"
  if minutes == 0 then throw "minutes must not be 0"
  -- Saskatchewan counts at most 40 hours in the week.
  let minutes := if p == .SK && basis != .period then min minutes 2400 else minutes
  let rate := RegularRate.rate basis amount minutes
  -- Saskatchewan, for pay by another basis than time: from the minimum wage to five times that.
  if p == .SK && basis == .period then
    let some m ← minimum j p | throw "the rate has limits on the minimum wage here: give date or minimumWage"
    return Json.mkObj [("rate", toJson (max m (min rate (5 * m))))]
  pure (Json.mkObj [("rate", toJson rate)])

def runHoliday (j : Json) : Except String Json := do
  let p ← check j ["wages", "days", "normal", "service", "rate", "minutes"] ["commission", "absent", "regularDay"]
  let commission ← flag j "commission" false
  let absent ← flag j "absent" false
  let regularDay ← flag j "regularDay" true
  if commission && !Holiday.commissions p then throw "we found no rule for commissions here"
  if has j "regularDay" && p != .AB then throw "regularDay is for Alberta"
  if has j "service" && (Holiday.service p).isNone then throw "service isn't counted here"
  let enough := match Holiday.service p, opt j "service" with
    | some (n, _), some s => decide (n ≤ s)
    | _, _ => true
  let eligible := enough && !(Holiday.shifts p && absent)
  let share : Except String Int := do pure (Holiday.share (← need j "wages") commission (p == .YT))
  let average : Except String Int := do
    let d ← need j "days"
    if d == 0 then throw "days must not be 0"
    pure (Holiday.average (← need j "wages") d)
  let normal (other : Except String Int) : Except String Int :=
    match opt j "normal" with | some n => pure n | none => other
  if has j "normal" && (Holiday.method p == .share || Holiday.method p == .average) then
    throw "normal isn't used here: give wages"
  let holiday ← if !eligible || !regularDay then pure 0 else match Holiday.method p with
    | .share => share
    | .average => average
    | .normalOrShare => normal share
    | .normalOrAverage => normal average
  let minutes := (opt j "minutes").getD 0
  let w ← if minutes == 0 then pure (⟨holiday, 0⟩ : Holiday.Worked) else do
    let rate ← need j "rate"
    if eligible then pure (Holiday.worked p holiday rate minutes)
    else if p == .BC then pure ⟨0, pay rate minutes⟩
    else if p == .ON then pure ⟨0, pay rate minutes 3 2⟩
    else throw "we found no rule for work on a holiday by an employee who doesn't qualify"
  pure (Json.mkObj [("eligible", toJson eligible), ("holidayPay", toJson w.holiday), ("workedPay", toJson w.worked),
    ("total", toJson (w.holiday + w.worked))])

def runVacation (j : Json) : Except String Json := do
  let p ← check j ["years", "wages"] []
  let years ← need j "years"
  if (Vacation.steps p).isEmpty then throw "we haven't read the vacation rule here"
  let s := Vacation.step p years.toNat
  pure (Json.mkObj [("weeks", toJson s.weeks), ("share", toJson [s.num, s.den]),
    ("pay", toJson (Vacation.pay p years.toNat (← need j "wages")))])

def runReporting (j : Json) : Except String Json := do
  let p ← check j ["rate", "minutes", "scheduled", "minimumWage"] ["date"]
  let rate ← need j "rate"
  let worked := (opt j "minutes").getD 0
  let some (least, atMinimum) := MinimumWage.reporting p ((opt j "scheduled").getD 180)
    | throw "we found no rule for reporting pay here"
  let min ← minimum j p
  if atMinimum && min.isNone then throw "reporting pay is on the minimum wage here: give date or minimumWage"
  -- New Brunswick: not for an employee paid twice the minimum wage or more.
  let applies := !(p == .NB && 2 * min.getD 0 ≤ rate)
  let floor := if applies then pay (if atMinimum then min.getD 0 else rate) least else 0
  let own := pay rate worked
  if p == .NL then
    return Json.mkObj [("paidMinutes", toJson (max worked least)),
      ("pay", toJson (own + pay (min.getD 0) (max 0 (least - worked))))]
  pure (Json.mkObj [("paidMinutes", toJson (if atMinimum || !applies then worked else max worked least)),
    ("pay", toJson (max own floor))])

def rulesJson : Json :=
  Json.mkObj [("specVersion", toJson specVersion), ("places", Json.mkObj (places.map fun (name, p) =>
    let o := Overtime.rule p
    let num (x : Option Int) : Json := (x.map toJson).getD Json.null
    (name, Json.mkObj [
      ("minimumWage", Json.mkObj [("last", toJson (MinimumWage.row p).last),
        ("rates", Json.arr ((MinimumWage.row p).rates.map fun (d, r) => Json.arr #[toJson d, num r]).toArray)]),
      ("overtime", Json.mkObj [("day", num o.day), ("week", toJson o.week), ("double", num o.double),
        ("onMinimumWage", toJson o.minimum), ("holiday", num o.holiday),
        ("dayOff", num (Overtime.dayOff p)),
        ("averaging", ((Overtime.averaging p).map fun (a, b) => toJson [a, b]).getD Json.null),
        ("groups", Json.mkObj ((Overtime.groups p).map fun (g, r, weeks) => (g, Json.mkObj [("day", num r.day),
          ("week", toJson r.week), ("weeks", toJson weeks), ("onMinimumWage", toJson r.minimum)])))]),
      ("regularRate", toJson ((RegularRate.allowed p).map fun b => (reprStr b).splitOn "." |>.getLast!)),
      ("holiday", Json.mkObj [("method", toJson (reprStr (Holiday.method p))), ("commissions", toJson (Holiday.commissions p)),
        ("service", ((Holiday.service p).map fun (n, what) => Json.arr #[toJson n, toJson what]).getD Json.null),
        ("shifts", toJson (Holiday.shifts p))]),
      ("vacation", Json.arr ((Vacation.steps p).map fun s =>
        Json.mkObj [("years", toJson s.years), ("weeks", toJson s.weeks), ("share", toJson [s.num, s.den])]).toArray),
      ("reporting", ((MinimumWage.reporting p 180).map fun (m, atMin) =>
        Json.mkObj [("minutes", toJson m), ("onMinimumWage", toJson atMin)]).getD Json.null)])))]

partial def loop (run : Json → Except String Json) (stdin stdout : IO.FS.Stream) : IO Unit := do
  let line ← stdin.getLine
  if line.isEmpty then return
  if !line.trimAscii.isEmpty then
    let out := match Json.parse line >>= run with
      | .ok j => j
      | .error msg => Json.mkObj [("error", toJson msg)]
    stdout.putStrLn out.compress
    stdout.flush
  loop run stdin stdout

def main (args : List String) : IO Unit := do
  let go run := do loop run (← IO.getStdin) (← IO.getStdout)
  match args with
  | ["minimum-wage"] => go runMinimum
  | ["overtime"] => go runOvertime
  | ["holiday"] => go runHoliday
  | ["vacation"] => go runVacation
  | ["reporting"] => go runReporting
  | ["averaging"] => go runAveraging
  | ["regular-rate"] => go runRegularRate
  | ["rules"] => IO.println rulesJson.pretty
  | _ => IO.eprintln "usage: oracle minimum-wage | overtime | holiday | vacation | reporting | averaging | regular-rate | rules"
