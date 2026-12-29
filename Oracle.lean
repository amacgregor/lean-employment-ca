import Lean.Data.Json
import Employment

/-!
# The command-line program

`oracle MODE` reads one JSON request on each line and writes one result. Money is in cents and time
in minutes. Every request has `place`: `CA` (the Canada Labour Code), or the two letters of
a province or territory. A request that can't be answered gives `{"error": "..."}`.

* `minimum-wage`: `date`, as `"2026-12-18"`. Gives `rate`. `kind`: a special minimum wage, such as
  `student`. `oracle rules` lists the kinds of each place. Then the result also has `unit`: what the
  rate is for, such as `hour` or `week`. The caller decides whether the employee gets that rate.
* `overtime`: one week. `minutes` worked on each day, in order, and `rate`, the hourly wage.
  `holidays`: how many holidays the week has. Leave out the time worked on them. In Quebec and
  Manitoba, `holidayMinutes` is the normal working time of those days, if not 8 hours each. In Quebec
  it also has the hours of vacation in the week, which count as worked. That time makes overtime
  start sooner, but it is never paid as overtime. `group`: a job with its own
  limits. `oracle rules` lists the groups of each place, and the days that `minutes` can have for
  each.
  `tenHourDays`: `true` in Saskatchewan for a week of four days of 10 hours. `dayOffMinutes`: time
  worked on a day off in a week with a holiday not worked, in the territories. Leave it out of
  `minutes`. `holidayDay`: in British Columbia, the number of the day in `minutes` that was a
  holiday and was worked. The result has the premium pay, and `holiday` has the average day's pay.
  `rates`: in Ontario, for a week at more than one rate, the rate of each part in `minutes`, in
  order. Then `minutes` has up to 14 parts, and the request has no `rate`. `carryMinutes`: for road
  work in Ontario, the time under the limit in the week before. `shortMonth`: `true` for one of
  Alberta's groups with 191 hours a month, in a first or last month of fewer than 191 hours. Then
  `minutes` has one week. `date` or
  `minimumWage`: needed in New Brunswick and Newfoundland and Labrador. Gives the minutes that are
  `regular`, `half` (at 1.5 times) and `double`, the `overtimeRate`, and `pay`. `underMinimum` is
  `true` if `rate` is under the minimum wage.
* `holiday`: one holiday. `wages` and `days`: the wages in the period before it, without overtime, and
  the days worked in it. In Yukon, the wages have the overtime and not the vacation pay. In Ontario, add the vacation pay that is payable for the period. `normal`: a normal day's pay, for an employee whose hours don't vary.
  `commission`: `true` for the rule for commissions. `service`: what the place counts to qualify. Left out, the employee has enough.
  `absent`: `true` for an absence without reason on the working day before or after. `regularDay`:
  `false` in Alberta if the holiday isn't a day that the employee normally works. `minutes` and `rate`:
  time worked on the holiday. Gives `eligible`, `holidayPay`, `workedPay` and `total`.
* `vacation`: `years` of employment completed, and `wages` of the year. Gives `weeks`, `share` as two
  numbers, and `pay`.
* `reporting`: an employee who reports to work. `rate`, `minutes` worked, `scheduled` minutes (180 if left out),
  and `date` or `minimumWage` where the minimum wage is used. Gives `paidMinutes` and `pay`.
* `averaging`: an agreement to average hours. Federal, Nova Scotia, Prince Edward Island, Ontario,
  Quebec and Yukon take the `minutes` worked in each week. Federal also takes `holidays`. Quebec takes
  `authorized`: `true` for an authorization of the CNESST, or for a collective agreement or a decree. The four places below take `weeks`, the
  `days` worked, and a list of the same length. In British Columbia and Alberta that list is
  `scheduled`, the hours of the agreement for each day. In Saskatchewan and Manitoba it is
  `dayLimits`, the hours of each day after which the agreement gives overtime. All take `rate`.
  `group`: `oilTruck` in Saskatchewan, for the yearly account of an oil truck driver. It takes the
  `minutes` of up to 53 weeks, and `holidays`. `finFishLiveIn` in British Columbia, for a worker who
  lives at a fin fish farm. It takes the `minutes` of 1 to 8 weeks.
  Gives `regular`, `half`, `double`, `overtimeRate` and `pay`.
* `regular-rate`: the hourly rate of an employee who isn't paid by the hour. `basis`: `weekly`,
  `biweekly`, `semimonthly`, `monthly`, `yearly`, `period` for the wages and the hours of a period,
  or `incentive` for pay by commission or by the piece, which takes only `rate`, the hourly rate of
  the part of the pay that is by time, if any. `amount`,
  and `minutes`: the regular working time in a week, or for `period` the time worked in the pay
  period. Gives `rate`.
* `termination`: the notice at the end of an employment. `years`, `months` and `days` of employment: 2
  years, 3 months and 5 days. `serviceDays`: the count of days, where the law counts days and the
  employee has less than a year (Alberta, Manitoba, Prince Edward Island, Saskatchewan, the
  Northwest Territories and Nunavut). Gives `weeks`, the employer's notice, and `employeeWeeks`,
  which is null where the law asks the employee for none. `weekWage`: the wages of a regular week, as
  the law of the place defines them. Or `weekWages`: the wages of the weeks that the law averages, in
  British Columbia (8), Alberta and Saskatchewan (up to 13) and Ontario (up to 12). `noticeGiven`: the
  weeks of notice that the employer gave. Gives `payWeeks` and `pay`, the wages for the rest. In Nova
  Scotia `causeOnly` is true with 10 years. The caller decides whether the employee has a notice.
* `severance`: federal, `dayWage`: 2 days for each completed year and at least 5, after a year.
  Ontario, `weekWage` and `payroll`: true for a payroll of $2.5 million or a closing that the Act
  names. With no notice given, add the weeks of the notice to the employment (section 65(4)).
* `group-termination`: the notice when an employer dismisses a group. `employees`: how many, at one
  place and in the period that the law names. `workforce`: all the employees there, in New Brunswick
  and Prince Edward Island. Gives `weeks`: 0 if they aren't a group. It is the notice to the
  government, and in most places to the employees. The caller reads the law for who receives it.
* `pay-period`: the gross pay of a pay period. Each part is a request of another mode, without `place`.
  `weeks`: a list of `overtime` requests. `holidays`: a list of `holiday` requests. `reporting`: a
  list of `reporting` requests. `vacation`: one `vacation` request, for vacation pay that is paid in
  the period. `wages`: what the vacation pay is on. Left out, it is the wages of the period that
  the law of the place counts, in Manitoba, New Brunswick, Nova Scotia, Ontario and Prince Edward
  Island. The other places are refused: give `wages`. The result of `vacation` has the `wages` used. `date` or `minimumWage`: used
  for each week and each `reporting` request that has neither. Put the time worked on a day of
  `reporting` in its week also: the pay period adds only `topUp`, what the pay for reporting is over
  the pay for that time. Leave the time worked on a holiday out of the week. Gives the result of each
  part, and `wages`, `holidayPay`, `reportingPay`, `vacationPay` and `gross`, their sum.
  `underMinimum` is `true` if a week is. An error in a part starts with the part, as `weeks 2:`.
* `roe`: Blocks 15A, 15B and 15C of a record of employment. It has no `place`. `payPeriod`: `weekly`,
  `biweekly`, `semimonthly`, `monthly` or `thirteen`, for 13 pay periods a year. `periods`: the pay
  periods of the employment since the last record, the final one first, each with the insurable
  `minutes` and `earnings`. Give a pay period with no work and no earnings as 0 and 0. `payments`:
  amounts that aren't the regular pay of a pay period, each with `kind` and `amount`. `oracle rules`
  lists the kinds. `period`: the number of the pay period in which it was paid, where the kind takes
  one: 1 is the final pay period. `minutes`: its insurable time, where the kind has insurable hours.
  For `accumulatedOvertime`, give only the time worked in the last 52 weeks. `paper`: `true` for a
  paper form. Gives `hours` for Block 15A, `earnings` for Block 15B, and `periods` for Block 15C.
* `rules`: prints the rates, limits and brackets as JSON.
* `fields`: prints the fields that each mode takes, as JSON. `scripts/check_schemas.py` uses it.

`minimumWage` is used before `date` if a request has both.
-/

open Lean Employment

def specVersion : String := "0.8.1"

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

/-- The fields of each mode, without `place`: those that are whole numbers, and the others. -/
def modeFields : List (String × List String × List String) :=
  [
   ("minimum-wage", [],
      ["date", "kind"]),
   ("overtime", ["rate", "holidays", "holidayMinutes", "minimumWage", "dayOffMinutes", "holidayDay", "carryMinutes"],
      ["minutes", "date", "group", "tenHourDays", "rates", "shortMonth"]),
   ("averaging", ["rate", "holidays", "weeks"],
      ["minutes", "days", "scheduled", "dayLimits", "authorized", "group"]),
   ("regular-rate", ["amount", "minutes", "minimumWage", "rate"],
      ["basis", "date"]),
   ("holiday", ["wages", "days", "normal", "service", "rate", "minutes"],
      ["commission", "absent", "regularDay"]),
   ("vacation", ["years", "wages"],
      []),
   ("termination", ["years", "months", "days", "serviceDays", "weekWage", "noticeGiven"],
      ["weekWages"]),
   ("group-termination", ["employees", "workforce"],
      []),
   ("severance", ["years", "months", "days", "dayWage", "weekWage"],
      ["payroll"]),
   ("reporting", ["rate", "minutes", "scheduled", "minimumWage"],
      ["date"]),
   ("pay-period", ["minimumWage"],
      ["date", "weeks", "holidays", "reporting", "vacation"]),
   ("roe", [], ["payPeriod", "periods", "payments", "paper"])]

/-- The fields of the parts of a `roe` request. -/
def roePeriodFields : List String := ["minutes", "earnings"]
def roePaymentFields : List String := ["kind", "amount", "minutes", "period"]

def checkMode (j : Json) (mode : String) : Except String Place :=
  match modeFields.find? (·.1 == mode) with
  | some (_, numbers, others) => check j numbers others
  | none => throw "unknown mode"

/-- What `oracle fields` prints: the fields that each mode takes. -/
def fieldsJson : Json :=
  Json.mkObj ((modeFields.map fun (m, numbers, others) =>
    (m, toJson ((if m == "roe" then [] else ["place"]) ++ numbers ++ others)))
    ++ [("roe.periods", toJson roePeriodFields), ("roe.payments", toJson roePaymentFields)])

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
  let p ← checkMode j "minimum-wage"
  let some d ← readDate j | throw "missing field date"
  if let .ok k := j.getObjVal? "kind" then
    let some (_, unit, row) := (MinimumWage.special p).find? (toJson ·.1 == k)
      | throw "no special minimum wage of that kind on file here"
    let some r := row.at d | throw "no minimum wage on file for that date"
    return Json.mkObj [("rate", toJson r), ("unit", toJson unit)]
  let some r := MinimumWage.rate p d | throw "no minimum wage on file for that date"
  pure (Json.mkObj [("rate", toJson r)])

def minutesList (j : Json) (field : String) (top : Int) : Except String (List Int) := do
  let .ok ms := j.getObjVal? field | throw s!"missing field {field}"
  let .ok ms := ms.getArr? | throw s!"{field} must be a list"
  ms.toList.mapM fun v => match v.getInt? with
    | .ok x => if 0 ≤ x && x ≤ top then pure x else throw s!"{field} has numbers from 0 to {top}"
    | .error _ => throw s!"{field} has numbers from 0 to {top}"

def runOvertime (j : Json) : Except String Json := do
  let p ← checkMode j "overtime"
  let (r, span) ← match j.getObjVal? "group" with
    | .error _ => pure (Overtime.rule p, 7)
    | .ok g => match (Overtime.groups p).find? (toJson ·.1 == g) with
      | some (_, r, span) => pure (r, span)
      | none => throw "unknown group for this place"
  -- Alberta, sections 21(2) and 35(2): in a first or last month of under 191 hours, a week of 44 hours.
  let short ← flag j "shortMonth" false
  if short && !(p == .AB && r.week == 11460) then throw "shortMonth is for Alberta's groups with 191 hours a month"
  let (r, span) := if short then ({ r with week := 2640 }, 7) else (r, span)
  -- New Brunswick, work for the Crown: the overtime is on the wage fixed for the job.
  if p == .NB && has j "group" && !has j "minimumWage" then throw "give the wage fixed for the job as minimumWage"
  let ten ← flag j "tenHourDays" false
  if ten && (p != .SK || has j "group") then throw "tenHourDays is for Saskatchewan, without a group"
  let r := if ten then { r with day := some 600 } else r
  if has j "rates" then
    -- Ontario: parts of the week at different rates, in order.
    if p != .ON || has j "group" then throw "rates is for Ontario"
    if has j "rate" || has j "holidays" then throw "rates takes only minutes"
    let parts ← minutesList j "minutes" 10080
    let rates ← minutesList j "rates" 100000000
    if parts.length == 0 || 14 < parts.length then throw "minutes has from 1 to 14 parts"
    if rates.length != parts.length then throw "rates has a rate for each part"
    if 10080 < parts.sum then throw "a week has at most 10080 minutes"
    let (regular, money) := Overtime.mixed r.week 0 (parts.zip rates)
    return Json.mkObj [("regular", toJson regular), ("half", toJson (parts.sum - regular)), ("double", toJson (0 : Int)),
      ("pay", toJson money)]
  let .ok ms := j.getObjVal? "minutes" | throw "missing field minutes"
  let .ok ms := ms.getArr? | throw "minutes must be a list"
  if ms.size == 0 || span < ms.size then throw s!"minutes has from 1 to {span} days"
  let days ← ms.toList.mapM fun v => match v.getInt? with
    | .ok x => if 0 ≤ x && x ≤ 1440 then pure x else throw "a day has from 0 to 1440 minutes"
    | .error _ => throw "a day has from 0 to 1440 minutes"
  let own ← need j "rate"
  if has j "holidayDay" then
    -- British Columbia: a holiday that was worked.
    if p != .BC || has j "group" || has j "holidays" then throw "holidayDay is for British Columbia, without holidays"
    let h := (opt j "holidayDay").getD 0
    if h < 1 || days.length < h then throw "holidayDay is the number of a day in minutes"
    let (half, double) := Overtime.holidayWeek (h.toNat - 1) 0 0 days
    let regular := days.sum - half - double
    let rate := Overtime.rate r own 0
    return Json.mkObj [("regular", toJson regular), ("half", toJson half), ("double", toJson double),
      ("overtimeRate", toJson rate), ("pay", toJson (pay own regular + pay rate half + pay own double 2))]
  let holidays := (opt j "holidays").getD 0
  if has j "holidayMinutes" && p != .QC && (p != .MB || holidays == 0) then
    throw "holidayMinutes is for Quebec, or a holiday in Manitoba"
  if span < holidays then throw s!"holidays is at most {span}"
  if 1440 * span < days.sum + (opt j "holidayMinutes").getD 0 then
    throw s!"minutes and holidayMinutes have at most {1440 * span} minutes together"
  -- Federal drivers: the Regulations give the week with one holiday, and not with two.
  if p == .CA && has j "group" && 1 < holidays then throw "we found no rule for two holidays in the week for this group"
  let short ← if holidays == 0 then pure ((opt j "holidayMinutes").getD 0) else match r.holiday with
    | none => throw "we found no rule for a holiday in the week here"
    | some h => pure ((opt j "holidayMinutes").getD (holidays * h))
  -- Ontario, road work: the hours under the limit in the week before raise the limit, by 22 hours at most.
  let carry := (opt j "carryMinutes").getD 0
  if has j "carryMinutes" && !(p == .ON && ((j.getObjVal? "group").toOption == some (toJson "roads") || (j.getObjVal? "group").toOption == some (toJson "roadStructures"))) then
    throw "carryMinutes is for road work in Ontario"
  if 1320 < carry then throw "carryMinutes is at most 1320"
  let short := short - carry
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
  let p ← checkMode j "averaging"
  -- Saskatchewan, section 3-5: an oil truck driver's hours over 40 in a week, less the hours under 40 in
  -- the other weeks, are paid once a year.
  let oil := p == .SK && (j.getObjVal? "group").toOption == some (toJson "oilTruck")
  -- British Columbia, section 37.12(7) of the Regulation: a worker who lives at a fin fish farm for 24
  -- hours a day has overtime after an average of 40 hours a week, in a period of 1 to 8 weeks.
  let fish := p == .BC && (j.getObjVal? "group").toOption == some (toJson "finFishLiveIn")
  if has j "group" && !oil && !fish then throw "unknown group for this place"
  let some a := (if oil then some { least := 1, most := 53 } else if fish then some { least := 1, most := 8 }
      else Overtime.averaging p)
    | throw "we found no rule for averaging here"
  let own ← need j "rate"
  let r := Overtime.rule p
  let rate := Overtime.rate r own 0
  match a.counting with
  | .weekly =>
    if has j "days" || has j "scheduled" || has j "dayLimits" || has j "weeks" then
      throw "averaging here takes the minutes of each week"
    let weeks ← minutesList j "minutes" 10080
    if weeks.length < a.least || a.most < weeks.length then throw s!"minutes has from {a.least} to {a.most} weeks"
    let holidays := (opt j "holidays").getD 0
    if holidays != 0 && p != .CA && !oil then throw "we found no rule for a holiday in an averaging period here"
    if 7 * weeks.length < holidays then throw s!"holidays is at most {7 * weeks.length}"
    let authorized ← flag j "authorized" false
    if has j "authorized" && p != .QC then throw "authorized is for Quebec"
    -- Quebec, by agreement: at most 4 weeks, and no week of more than 10 hours over the standard week.
    if p == .QC && !authorized && (4 < weeks.length || weeks.any (r.week + 600 < ·)) then
      throw "without an authorization, Quebec allows 4 weeks, each of at most 50 hours"
    -- Federal, section 6(7), and Saskatchewan's oil truck drivers: 8 hours less for each holiday.
    -- Only time worked is overtime, so the period is never shorter than no time at all.
    let over := max 0 (weeks.sum - max 0 (r.week * weeks.length - 480 * holidays))
    pure (Json.mkObj [("regular", toJson (weeks.sum - over)), ("half", toJson over), ("double", toJson (0 : Int)),
      ("overtimeRate", toJson rate), ("pay", toJson (pay own (weeks.sum - over) + pay rate over))])
  | counting =>
    if has j "minutes" || has j "holidays" || has j "authorized" then
      throw "averaging here takes the days, and the number of weeks"
    let n ← need j "weeks"
    if n < a.least || a.most < n then throw s!"weeks is from {a.least} to {a.most}"
    let days ← minutesList j "days" 1440
    if days.length == 0 || 7 * n < days.length then throw s!"days has from 1 to {7 * n} days"
    let field := if counting == .scheduled then "scheduled" else "dayLimits"
    if has j (if counting == .scheduled then "dayLimits" else "scheduled") then throw s!"averaging here takes {field}"
    let limits ← minutesList j field 1440
    if limits.length != days.length then throw s!"{field} has a number for each day"
    if counting == .limits && limits.any (720 < ·) then throw "a day has overtime after 12 hours at most"
    let s ← if p == .BC then
        if 2400 * n < limits.sum then throw "the schedule has at most 40 hours a week on average"
        pure (Overtime.britishColumbia n limits days)
      else
        let limits := if counting == .scheduled then limits.map (max 480) else limits
        let over := Overtime.arranged r.week n limits days
        pure ({ regular := days.sum - over, half := over, double := 0 } : Overtime.Split)
    pure (Json.mkObj [("regular", toJson s.regular), ("half", toJson s.half), ("double", toJson s.double),
      ("overtimeRate", toJson rate), ("pay", toJson (pay own s.regular + pay rate s.half + pay own s.double 2))])

def runRegularRate (j : Json) : Except String Json := do
  let p ← checkMode j "regular-rate"
  let .ok b := j.getObjVal? "basis" | throw "missing field basis"
  let some (_, basis) := RegularRate.bases.find? (toJson ·.1 == b) | throw "unknown basis"
  if !(RegularRate.allowed p).contains basis then throw "we found no rule for this basis here"
  if basis == .incentive then
    -- The minimum wage, or the hourly rate of the part of the pay that is by time if that is more.
    if has j "amount" || has j "minutes" then throw "incentive takes only rate"
    let some m ← minimum j p | throw "the rate is the minimum wage here: give date or minimumWage"
    return Json.mkObj [("rate", toJson (max m ((opt j "rate").getD 0)))]
  if has j "rate" then throw "rate is for incentive"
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
  let p ← checkMode j "holiday"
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
  let p ← checkMode j "vacation"
  let years ← need j "years"
  if (Vacation.steps p).isEmpty then throw "we haven't read the vacation rule here"
  let s := Vacation.step p years.toNat
  -- Quebec, section 67 of the Act: in the first year, a working day for each month, and not 2 weeks.
  let weeks := if p == .QC && years == 0 then Json.null else toJson s.weeks
  pure (Json.mkObj [("weeks", weeks), ("share", toJson [s.num, s.den]),
    ("pay", toJson (Vacation.pay p years.toNat (← need j "wages")))])

def service (j : Json) : Except String Termination.Service := do
  let s : Termination.Service := ⟨(← need j "years").toNat, ((opt j "months").getD 0).toNat, ((opt j "days").getD 0).toNat⟩
  if 11 < s.months then throw "months is from 0 to 11: put the rest in years"
  if 31 < s.days then throw "days is from 0 to 31: put the rest in months"
  pure s

def runTermination (j : Json) : Except String Json := do
  let p ← checkMode j "termination"
  let s ← service j
  let total := (opt j "serviceDays").map (·.toNat)
  let some weeks := Termination.weeks (Termination.employer p) s total
    | throw "the law counts days here in the first year: give serviceDays"
  let employee := if (Termination.employee p).isEmpty then Json.null
    else toJson (Termination.weeks (Termination.employee p) s total)
  -- A part of the notice given, and wages for the rest: where the law says so.
  if has j "noticeGiven" && ![Place.CA, .AB, .BC, .MB, .ON, .QC].contains p then
    throw "we found no rule here for a part of the notice with pay for the rest"
  let owed := weeks - ((opt j "noticeGiven").getD 0).toNat
  let pay ← match j.getObjVal? "weekWages" with
    | .ok v => do
      -- The weeks that the law names: British Columbia, the last 8 weeks of normal hours. Alberta and
      -- Saskatchewan, the last 13 weeks worked. Ontario, the weeks worked in the last 12.
      let some most := (match p with | .BC => some 8 | .AB | .SK => some 13 | .ON => some 12 | _ => none)
        | throw "the law has no average of weeks here: give weekWage"
      if has j "weekWage" then throw "give weekWage or weekWages, not both"
      let .ok a := v.getArr? | throw "weekWages must be a list"
      let ws ← a.toList.mapM fun x => match x.getInt? with
        | .ok n => if n < 0 then throw "weekWages must not be negative" else pure n
        | .error _ => throw "weekWages must be whole numbers"
      if ws.isEmpty || most < ws.length || (p == .BC && ws.length != 8) then
        throw (if p == .BC then "weekWages has 8 weeks here" else s!"weekWages has from 1 to {most} weeks here")
      pure (toJson (Termination.average ws owed))
    | .error _ => pure (match opt j "weekWage" with | some w => toJson (w * owed) | none => Json.null)
  pure (Json.mkObj ([("weeks", toJson weeks), ("employeeWeeks", employee), ("payWeeks", toJson owed), ("pay", pay)] ++
    -- Nova Scotia, section 71: with 10 years, the employer dismisses only for just cause.
    (if p == .NS && 10 ≤ s.years then [("causeOnly", toJson true)] else [])))

def runGroup (j : Json) : Except String Json := do
  let p ← checkMode j "group-termination"
  let n := (← need j "employees").toNat
  if has j "workforce" && !Termination.quarter p then throw "workforce is for New Brunswick and Prince Edward Island"
  let enough ← if Termination.quarter p then do
      let all ← need j "workforce"
      if all.toNat < n then throw "workforce has the employees of the group too"
      pure (decide (all.toNat ≤ 4 * n))
    else pure true
  pure (Json.mkObj [("weeks", toJson (if enough then Termination.groupWeeks p n else 0))])

def runSeverance (j : Json) : Except String Json := do
  let p ← checkMode j "severance"
  let s ← service j
  match p with
  | .CA =>
    if has j "payroll" || has j "weekWage" then throw "federal severance pay takes dayWage"
    let d := Termination.severanceDays s.years
    pure (Json.mkObj [("days", toJson d), ("pay", toJson ((← need j "dayWage") * d))])
  | .ON =>
    if has j "dayWage" then throw "Ontario severance pay takes weekWage"
    -- Section 64: 5 years, and a payroll of $2.5 million or the closing of a business with 50 employees.
    let .ok (.bool payroll) := j.getObjVal? "payroll" | throw "payroll must be true or false"
    let w ← need j "weekWage"
    let due := payroll && 5 ≤ s.years
    pure (Json.mkObj [("eligible", toJson due),
      ("pay", toJson (if due then Termination.severance w s.years s.months else 0))])
  | _ => throw "the law has no severance pay here"

def runReporting (j : Json) : Except String Json := do
  let p ← checkMode j "reporting"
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

/-- The parts of a pay period in `field`: each is a request without `place`. Gives each request and its result. -/
def periodParts (j : Json) (field : String) (dated : Bool) (run : Json → Except String Json) :
    Except String (List (Json × Json)) := do
  let .ok xs := j.getObjVal? field | return []
  let .ok xs := xs.getArr? | throw s!"{field} must be a list"
  let .ok place := j.getObjVal? "place" | throw "missing field place"
  xs.toList.zipIdx.mapM fun (x, i) => do
    let .obj _ := x | throw s!"{field} has requests"
    if has x "place" then throw s!"{field} {i + 1}: leave out place"
    let own := has x "date" || has x "minimumWage"
    let x := ["date", "minimumWage"].foldl (fun x k => match j.getObjVal? k with
      | .ok v => if dated && !own then x.setObjVal! k v else x
      | .error _ => x) (x.setObjVal! "place" place)
    match run x with
    | .ok r => pure (x, r)
    | .error e => throw s!"{field} {i + 1}: {e}"

def runPeriod (j : Json) : Except String Json := do
  let p ← checkMode j "pay-period"
  let _ ← readDate j
  let field (r : Json) (k : String) : Int := ((r.getObjVal? k).toOption.bind (·.getInt?.toOption)).getD 0
  let weeks ← periodParts j "weeks" true runOvertime
  let holidays ← periodParts j "holidays" false runHoliday
  let reporting ← periodParts j "reporting" true runReporting
  let reporting := reporting.map fun (x, r) =>
    r.setObjVal! "topUp" (toJson (PayPeriod.topUp (field r "pay") (pay (field x "rate") (field x "minutes"))))
  -- The wages that the vacation pay is on, if the request has none.
  let base : Except String Int := do
    let some rule := Vacation.base p | throw "vacation: we found no rule for the wages of the vacation pay here: give wages"
    let part (k : Vacation.Part) (amount : Int) : Except String Int :=
      if amount == 0 then pure 0 else match rule k with
        | some true => pure amount
        | some false => pure 0
        | none => throw "vacation: the law doesn't say if a part of this pay is in the wages of the vacation pay: give wages"
    let ws ← weeks.mapM fun (x, r) => do
      let regular := if has x "rate" then pay (field x "rate") (field r "regular") else field r "pay"
      let over ← part .overtime (field r "pay" - regular)
      pure (PayPeriod.weekBase (over != 0) (field r "pay") regular)
    let hs ← holidays.mapM fun (_, r) => do
      pure ((← part .holiday (field r "holidayPay")) + (← part .holidayWork (field r "workedPay")))
    let rs ← reporting.mapM fun r => part .reporting (field r "topUp")
    pure (ws.sum + hs.sum + rs.sum)
  let vacation ← match j.getObjVal? "vacation" with
    | .error _ => pure []
    | .ok v => do
      let .obj _ := v | throw "vacation must be a request"
      let v ← if has v "wages" then pure v else do pure (v.setObjVal! "wages" (toJson (← base)))
      periodParts (j.setObjVal! "vacation" (Json.arr #[v])) "vacation" false runVacation
  if weeks.isEmpty && holidays.isEmpty && reporting.isEmpty && vacation.isEmpty then
    throw "a pay period has weeks, holidays, reporting or vacation"
  let parts : PayPeriod.Parts := ⟨weeks.map (field ·.2 "pay"), holidays.map (field ·.2 "total"),
    reporting.map (field · "topUp"), (vacation.map (field ·.2 "pay")).sum⟩
  let under := weeks.any fun (_, r) => (r.getObjVal? "underMinimum").toOption == some (toJson true)
  pure (Json.mkObj ([("weeks", Json.arr (weeks.map (·.2)).toArray), ("holidays", Json.arr (holidays.map (·.2)).toArray),
    ("reporting", Json.arr reporting.toArray)]
    ++ (vacation.map fun (x, r) => ("vacation", r.setObjVal! "wages" (toJson (field x "wages"))))
    ++ [("wages", toJson parts.weeks.sum), ("holidayPay", toJson parts.holidays.sum),
      ("reportingPay", toJson parts.reporting.sum), ("vacationPay", toJson parts.vacation),
      ("gross", toJson (PayPeriod.gross parts))]
    ++ (if under then [("underMinimum", toJson true)] else [])))

/-- A whole number that isn't negative, if the request has the field. -/
def whole (j : Json) (k : String) : Except String (Option Int) :=
  match j.getObjVal? k with
  | .error _ => pure none
  | .ok v => match v.getInt? with
    | .ok x => if x < 0 then throw s!"{k} must not be negative" else pure (some x)
    | .error _ => throw s!"{k} must be a whole number"

def only (j : Json) (what : String) (allowed : List String) : Except String Unit := do
  let .ok o := j.getObj? | throw s!"{what} must be an object"
  for (k, _) in o.toList do
    if !allowed.contains k then throw s!"unknown field {k}"

def runRoe (j : Json) : Except String Json := do
  only j "a request" (((modeFields.find? (·.1 == "roe")).map (·.2.2)).getD [])
  let .ok t := j.getObjVal? "payPeriod" | throw "missing field payPeriod"
  let some (_, t) := Roe.payTypes.find? (toJson ·.1 == t) | throw "unknown payPeriod"
  let paper ← flag j "paper" false
  let .ok ps := j.getObjVal? "periods" | throw "missing field periods"
  let .ok ps := ps.getArr? | throw "periods must be a list"
  if ps.isEmpty then throw "periods has the final pay period at least"
  let periods ← ps.toList.mapM fun x => do
    only x "a pay period" roePeriodFields
    let some m ← whole x "minutes" | throw "missing field minutes"
    let some e ← whole x "earnings" | throw "missing field earnings"
    pure (m, e)
  let pays ← match j.getObjVal? "payments" with
    | .error _ => pure []
    | .ok v => do
      let .ok v := v.getArr? | throw "payments must be a list"
      v.toList.mapM fun x => do
        only x "a payment" roePaymentFields
        let .ok k := x.getObjVal? "kind" | throw "missing field kind"
        let some k := Roe.kinds.find? (toJson ·.name == k) | throw "unknown kind"
        let some amount ← whole x "amount" | throw "missing field amount"
        let minutes ← whole x "minutes"
        if minutes.isSome && !k.hours then throw s!"{k.name} has no insurable hours: leave out minutes"
        let period ← whole x "period"
        let period ← match k.place, period with
          | .last, some _ => throw s!"{k.name} goes to the final pay period: leave out period"
          | .paid, none => throw s!"{k.name} goes to the pay period in which it was paid: give period"
          | _, n => pure (n.getD 1)
        if period < 1 || periods.length < period then throw "period is the number of a pay period in periods"
        pure (k, (⟨period.toNat - 1, amount⟩ : Roe.Payment), minutes.getD 0)
  let insured := pays.filter (·.1.insurable)
  let earnings := Roe.allocate (periods.map (·.2)) (insured.map (·.2.1))
  let extra := (insured.map (·.2.2)).sum
  pure (Json.mkObj [("hours", toJson (Roe.hours (Roe.minutesA t (periods.map (·.1)) extra))),
    ("earnings", toJson (Roe.blockB t earnings)),
    ("periods", toJson (Roe.blockC t paper earnings))])

def rulesJson : Json :=
  Json.mkObj [("specVersion", toJson specVersion),
    ("roe", Json.mkObj [("payPeriods", Json.mkObj (Roe.payTypes.map fun (n, t) => (n, Json.mkObj [
        ("hours", toJson (Roe.hoursMax t)), ("earnings", toJson (Roe.earningsMax t))]))),
      ("kinds", Json.mkObj (Roe.kinds.map fun k => (k.name, Json.mkObj [("insurable", toJson k.insurable),
        ("hours", toJson k.hours), ("period", toJson ((reprStr k.place).splitOn "." |>.getLast!))])))]),
    ("places", Json.mkObj (places.map fun (name, p) =>
    let o := Overtime.rule p
    let num (x : Option Int) : Json := (x.map toJson).getD Json.null
    (name, Json.mkObj [
      ("minimumWage", Json.mkObj [("last", toJson (MinimumWage.row p).last),
        ("rates", Json.arr ((MinimumWage.row p).rates.map fun (d, r) => Json.arr #[toJson d, num r]).toArray),
        ("special", Json.mkObj ((MinimumWage.special p).map fun (k, unit, row) => (k, Json.mkObj [("unit", toJson unit),
          ("last", toJson row.last), ("rates", Json.arr (row.rates.map fun (d, r) => Json.arr #[toJson d, num r]).toArray)])))]),
      ("overtime", Json.mkObj [("day", num o.day), ("week", toJson o.week), ("double", num o.double),
        ("onMinimumWage", toJson o.minimum), ("holiday", num o.holiday),
        ("dayOff", num (Overtime.dayOff p)),
        ("averaging", ((Overtime.averaging p).map fun a => Json.mkObj [("least", toJson a.least), ("most", toJson a.most),
          ("counting", toJson ((reprStr a.counting).splitOn "." |>.getLast!))]).getD Json.null),
        ("groups", Json.mkObj ((Overtime.groups p).map fun (g, r, span) => (g, Json.mkObj [("day", num r.day),
          ("week", toJson r.week), ("days", toJson span), ("holiday", num r.holiday), ("onMinimumWage", toJson r.minimum)])))]),
      ("regularRate", toJson ((RegularRate.allowed p).map fun b => (reprStr b).splitOn "." |>.getLast!)),
      ("holiday", Json.mkObj [("method", toJson (reprStr (Holiday.method p))), ("commissions", toJson (Holiday.commissions p)),
        ("service", ((Holiday.service p).map fun (n, what) => Json.arr #[toJson n, toJson what]).getD Json.null),
        ("shifts", toJson (Holiday.shifts p))]),
      ("vacation", Json.arr ((Vacation.steps p).map fun s =>
        Json.mkObj [("years", toJson s.years), ("weeks", toJson s.weeks), ("share", toJson [s.num, s.den])]).toArray),
      ("vacationBase", ((Vacation.base p).map fun f => Json.mkObj ([("overtime", Vacation.Part.overtime),
        ("holiday", .holiday), ("holidayWork", .holidayWork), ("reporting", .reporting)].map fun (k, part) =>
          (k, ((f part).map toJson).getD Json.null))).getD Json.null),
      ("termination", Json.mkObj ([("employer", Termination.employer p), ("employee", Termination.employee p)].map fun (k, t) =>
        (k, Json.arr (t.map fun st => Json.mkObj [("unit", toJson (if st.bound.unit == .days then "days" else "months")),
          ("n", toJson st.bound.n), ("after", toJson st.bound.after), ("weeks", toJson st.weeks)]).toArray))),
      ("groupTermination", Json.mkObj [("quarter", toJson (Termination.quarter p)),
        ("steps", Json.arr ((Termination.group p).map fun (n, w) => Json.mkObj [("employees", toJson n), ("weeks", toJson w)]).toArray)]),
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
  | ["termination"] => go runTermination
  | ["severance"] => go runSeverance
  | ["group-termination"] => go runGroup
  | ["pay-period"] => go runPeriod
  | ["roe"] => go runRoe
  | ["rules"] => IO.println rulesJson.pretty
  | ["fields"] => IO.println fieldsJson.compress
  | _ => IO.eprintln "usage: oracle minimum-wage | overtime | holiday | vacation | reporting | averaging | regular-rate | termination | severance | group-termination | pay-period | roe | rules | fields"
