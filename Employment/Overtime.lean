import Employment.MinimumWage

/-!
# Overtime in one week

Each place has a standard week, and most have a standard day too. There are two ways to put daily
and weekly overtime together:

* The greater of the two totals (the federal page, Alberta and Saskatchewan).
* Daily overtime, then what is over the standard week when each day counts only up to the standard
  day (British Columbia, section 40(3)).

`methods_agree` proves that they always give the same number of minutes.

New Brunswick and Newfoundland and Labrador set overtime at 1.5 times the minimum wage, and not the
employee's own. An employee who earns more than that keeps their own rate.

`groups` has the jobs with their own limits that we have read. `averaged` is for an agreement to
average the hours of some weeks.

Not covered: time off in place of overtime pay, and the jobs with no overtime.
-/

namespace Employment.Overtime

structure Rule where
  /-- The standard day, if there is one, and the standard week. -/
  day : Option Int
  week : Int
  /-- From this many minutes in a day the rate is double. -/
  double : Option Int := none
  /-- Whether overtime is 1.5 times the minimum wage. -/
  minimum : Bool := false
  /-- How much shorter the standard week is for each holiday in it. -/
  holiday : Option Int := none

def rule : Place → Rule
  | .CA => { day := some 480, week := 2400, holiday := some 480 }
  | .AB => { day := some 480, week := 2640, holiday := some 0 }
  | .BC => { day := some 480, week := 2400, double := some 720 }
  -- Section 24 counts the normal hours of a holiday not worked as worked, as Quebec does.
  | .MB => { day := some 480, week := 2400, holiday := some 480 }
  -- Section 19(2) leaves the hours worked on a holiday out of the week.
  | .NB => { day := none, week := 2640, minimum := true, holiday := some 0 }
  | .NL => { day := none, week := 2400, minimum := true }
  | .NS => { day := none, week := 2880 }
  | .NT => { day := some 480, week := 2400, holiday := some 480 }
  | .NU => { day := some 480, week := 2400, holiday := some 480 }
  -- Ontario doesn't count the hours of a holiday that are paid at 1.5 times.
  | .ON => { day := none, week := 2640, holiday := some 0 }
  | .PE => { day := none, week := 2640 }
  -- Quebec counts the normal hours of a holiday as worked, which is the same as a shorter week.
  | .QC => { day := none, week := 2400, holiday := some 480 }
  | .SK | .YT => { day := some 480, week := 2400, holiday := some 480 }

/-- Jobs with their own limits, and the days that the limit covers: 7, 14, or 31 for a month.
Nova Scotia: the Minimum Wage Order (General), and sections 6 and 7 of the order for construction.
Alberta: Part 3 of the Regulation. Federal: sections 5 and 6 of the Motor Vehicle Operators Hours of Work
Regulations, and the lay-day plans of the two regulations for shipping employees. Quebec: the CNESST page on the standard
work week. Ontario: the ontario.ca guide to industries and jobs with special rules. Saskatchewan:
sections 3-2, 3-3 and 3-7 of The Employment Standards Regulations, 2025. Alberta's caregivers: section
43.4 of the Regulation, 12 hours in a day or 264 in a month. New Brunswick: Regulation 2007-34, for road
and bridge work for the Crown, on the wage that the Regulation fixes for the job. -/
def groups : Place → List (String × Rule × Nat)
  | .NS => [("minimumRate", { day := none, week := 2880, minimum := true }, 7),
            ("transport", { day := none, week := 5760, minimum := true }, 14),
            ("construction", { day := none, week := 6600 }, 14)]
  | .AB => [("ambulance", { day := some 600, week := 3600, holiday := some 0 }, 7),
            ("irrigation", { day := some 540, week := 3240, holiday := some 0 }, 7),
            ("trucking", { day := some 600, week := 3000, holiday := some 0 }, 7),
            ("taxi", { day := some 600, week := 3600, holiday := some 0 }, 7),
            ("roadConstruction", { day := some 600, week := 2640, holiday := some 0 }, 7),
            ("geophysical", { day := some 600, week := 11460, holiday := some 0 }, 31),
            ("logging", { day := some 600, week := 11460, holiday := some 0 }, 31),
            ("oilwell", { day := some 720, week := 11460, holiday := some 0 }, 31),
            ("surveying", { day := some 600, week := 11460, holiday := some 0 }, 31),
            ("fieldCatering", { day := some 600, week := 11460, holiday := some 0 }, 31),
            ("roadMaintenance", { day := some 600, week := 11460, holiday := some 0 }, 31),
            ("caregiver", { day := some 720, week := 15840, holiday := some 0 }, 31)]
  -- British Columbia's Regulation: sections 37.3, 37.1, 34.2, 37.7 and 37.9. None has double time but the
  -- silviculture worker, who has no standard week.
  | .BC => [("longHaulTruck", { day := none, week := 3600 }, 7),
            ("shortHaulTruck", { day := some 540, week := 2700 }, 7),
            ("taxi", { day := none, week := 7200 }, 14),
            ("brandInspector", { day := none, week := 7200 }, 14),
            ("interiorLogger", { day := some 480, week := 2400 }, 7),
            ("silviculture", { day := some 480, week := 10080, double := some 720 }, 7)]
  -- Manitoba: the Construction Industry Minimum Wage Regulation, sections 5, 6, 11 and 12, and section 17
  -- of the Employment Standards Regulation for landscaping from April 15 to November 30.
  | .MB => [("buildingConstruction", { day := some 600, week := 2400 }, 7),
            ("heavyConstruction", { day := none, week := 3000 }, 7),
            ("heavyConstructionWinnipegWinter", { day := none, week := 2880 }, 7),
            ("landscaping", { day := some 600, week := 3000, holiday := some 480 }, 7)]
  | .NB => [("crownRoadWork", { day := none, week := 3000, minimum := true, holiday := some 0 }, 7)]
  | .CA => [("cityDriver", { day := some 540, week := 2700, holiday := some 540 }, 7),
            ("highwayDriver", { day := none, week := 3600, holiday := some 600 }, 7),
            -- A lay-day plan has a standard day and no standard week: 10080 minutes are a whole week.
            ("shipTwelveHours", { day := some 720, week := 10080, holiday := some 0 }, 7),
            ("shipEightHours", { day := some 480, week := 10080, holiday := some 0 }, 7)]
  | .ON => [("roads", { day := none, week := 3300, holiday := some 0 }, 7),
            ("roadStructures", { day := none, week := 3000, holiday := some 0 }, 7),
            ("sewerWatermain", { day := none, week := 3000, holiday := some 0 }, 7),
            ("localCartage", { day := none, week := 3000, holiday := some 0 }, 7),
            ("highwayTransport", { day := none, week := 3600, holiday := some 0 }, 7),
            ("seasonalHospitality", { day := none, week := 3000, holiday := some 0 }, 7),
            ("produceProcessing", { day := none, week := 3000, holiday := some 0 }, 7)]
  | .QC => [("securityFirm", { day := none, week := 2640, holiday := some 480 }, 7),
            ("forestry", { day := none, week := 2820, holiday := some 480 }, 7),
            ("remote", { day := none, week := 3300, holiday := some 480 }, 7),
            ("security", { day := none, week := 3600, holiday := some 480 }, 7)]
  | .SK => [("newspaper", { day := none, week := 4800, holiday := some 480 }, 14),
            ("hogOperation", { day := some 600, week := 4800, holiday := some 480 }, 14),
            ("highwayConstruction", { day := none, week := 6000, holiday := some 480 }, 14)]
  | _ => []

/-- Work on a day off in a week with a holiday not worked: the rate, as `num / 2`. Nunavut section 26,
the Northwest Territories section 23(3), and Yukon section 32. -/
def dayOff : Place → Option Int
  | .NT | .NU => some 4
  | .YT => some 3
  | _ => none

/-- The overtime of some weeks that are averaged. -/
def averaged (week : Int) (weeks : List Int) : Int := max 0 (weeks.sum - week * weeks.length)

/-- Nova Scotia's guide: 192 hours in a cycle of 4 weeks have no overtime, and 200 have 8. -/
example : [averaged 2880 [3600, 3600, 2160, 2160], averaged 2880 [3600, 3600, 2400, 2400]] = [0, 480] := by decide

def total (days : List Int) : Int := days.sum

/-- What is over `top` in each day. -/
def over (top : Int) (days : List Int) : Int := (days.map fun d => max 0 (d - top)).sum

def greater (day week : Int) (days : List Int) : Int := max (over day days) (total days - week)

def capped (day week : Int) (days : List Int) : Int :=
  over day days + max 0 ((days.map (min day)).sum - week)

structure Split where
  regular : Int
  /-- At 1.5 times, and at double. -/
  half : Int
  double : Int
  deriving DecidableEq, Repr

/-- How the hours of an averaging agreement are counted. `weekly`: only the total of the weeks.
`scheduled`: a day has overtime after its scheduled hours, or after 8 hours if fewer were scheduled.
`limits`: the agreement gives the hours of each day after which overtime starts. -/
inductive Counting where
  | weekly | scheduled | limits
  deriving DecidableEq, Repr

structure Averaging where
  least : Nat
  most : Nat
  counting : Counting := .weekly

/-- Agreements to average hours. Federal: section 6 of the Regulations, which gives no longest
period. Nova Scotia: the guide's fixed cycle, also with no longest period. For those two, 52 weeks is
only a limit of the program. Prince Edward Island: section 25. Ontario: the guide, 2 to 4 weeks.
Quebec: section 53 of the Act, 4 weeks by agreement. With an authorization the Act gives no longest
period, so 52 weeks is only a limit of the program. British Columbia: section
37. Alberta: the alberta.ca page on averaging arrangements. Saskatchewan: the page on modified work
arrangements. Manitoba: section 11.1 of the Code. Yukon: section 11 of the Act, an agreement for days
of up to 12 hours, with overtime after 80 hours in two weeks. -/
def averaging : Place → Option Averaging
  | .CA | .NS => some { least := 2, most := 52 }
  | .PE | .ON => some { least := 2, most := 4 }
  | .QC => some { least := 2, most := 52 }
  | .BC => some { least := 1, most := 4, counting := .scheduled }
  | .AB => some { least := 1, most := 52, counting := .scheduled }
  | .SK => some { least := 1, most := 4, counting := .limits }
  | .MB => some { least := 1, most := 12, counting := .limits }
  | .YT => some { least := 2, most := 2 }
  | _ => none

/-- The time worked after the limit of each day. -/
def daily (limits days : List Int) : Int := ((days.zip limits).map fun (w, l) => max 0 (w - l)).sum

/-- British Columbia, section 37. Double after 12 hours in a day. 1.5 times after the scheduled hours
of the day, or after 8 hours if fewer were scheduled. 1.5 times after an average of 40 hours a week,
for which only the first 12 hours of a day count, and not the time already paid as overtime. -/
def britishColumbia (weeks : Int) (scheduled days : List Int) : Split :=
  let first := days.map (min 720)
  let day := daily (scheduled.map (max 480)) first
  let week := max 0 (first.sum - day - 2400 * weeks)
  let double := over 720 days
  { regular := days.sum - day - week - double, half := day + week, double }

/-- The guide's examples for section 37(6) and (7). -/
example : [britishColumbia 1 [600, 720, 480, 240] [660, 780, 540, 300],
    britishColumbia 1 [600, 600, 600, 600, 0] [600, 600, 600, 720, 240]] =
    [⟨2100, 120, 60⟩, ⟨2400, 360, 0⟩] := by decide

/-- Alberta, Saskatchewan and Manitoba: the greater of the daily overtime and the overtime of the
period. -/
def arranged (week weeks : Int) (limits days : List Int) : Int :=
  max (daily limits days) (max 0 (days.sum - week * weeks))

/-- Saskatchewan's example: three days of 12 hours and one of 4 have no overtime. -/
example : arranged 2400 1 [720, 720, 720, 240] [720, 720, 720, 240] = 0 := by decide

/-- British Columbia, a week with a holiday that was worked, from the guide to section 40. The time
worked on the holiday counts for the week. The holiday pays 1.5 times, and double after 12 hours. Time
that is both on the holiday and over 40 hours is paid 1.5 times once. `cum` is the time of the week so
far, with the first 8 hours of each day. Gives the time at 1.5 times and at double. -/
def holidayWeek (h : Nat) : Nat → Int → List Int → Int × Int
  | _, _, [] => (0, 0)
  | i, cum, w :: rest =>
    let s := min w 480
    let weekly := max 0 (cum + s - 2400) - max 0 (cum - 2400)
    let (half, double) := holidayWeek h (i + 1) (cum + s) rest
    (half + (if i = h then min w 720 else min w 720 - s + weekly), double + max 0 (w - 720))

/-- The guide's examples: six days of 8 hours, with the holiday on the first day and on the last. -/
example : [holidayWeek 0 0 0 [480, 480, 480, 480, 480, 480], holidayWeek 5 0 0 [480, 480, 480, 480, 480, 480]] =
    [(960, 0), (480, 0)] := by decide

/-- Ontario: with two rates in a week, an hour of overtime pays 1.5 times the rate of the work in that
hour. `parts` has the time and the rate of each part of the week, in order. Gives the regular time
and the pay. -/
def mixed (week : Int) : Int → List (Int × Int) → Int × Int
  | _, [] => (0, 0)
  | cum, (w, rate) :: rest =>
    let regular := max 0 (min w (week - cum))
    let (time, money) := mixed week (cum + w) rest
    (time + regular, money + pay rate regular + pay (roundDiv (3 * rate) 2) (w - regular))

/-- Ontario's example: after 44 hours, two hours at $20 and two at $25 pay $135 of overtime. -/
example : (mixed 2640 0 [(2640, 2000), (120, 2000), (120, 2500)]).2 - pay 2000 2640 = 13500 := by decide

/-- `short` is how much shorter the standard week is. Overtime is pay for the hours worked over the
standard week. The hours of a holiday or of vacation that count as worked make overtime start sooner
(Quebec, sections 55 and 56 of the Act; Manitoba, section 24 of the Code). They aren't hours worked,
so they are never paid as overtime: the week is never shorter than no time at all. -/
def split (r : Rule) (short : Int) (days : List Int) : Split :=
  let week := max 0 (r.week - short)
  let all := match r.day with
    | some d => greater d week days
    | none => max 0 (total days - week)
  let double := (r.double.map (over · days)).getD 0
  { regular := total days - all, half := all - double, double }

/-- The overtime rate. `minimum` is the minimum wage. -/
def rate (r : Rule) (own minimum : Int) : Int :=
  if r.minimum then max own (roundDiv (3 * minimum) 2) else roundDiv (3 * own) 2

/-! ## Theorems -/

theorem over_capped (top : Int) (days : List Int) : (days.map (min top)).sum = total days - over top days := by
  induction days with
  | nil => simp [total, over]
  | cons d ds ih =>
    simp only [total, over, List.map_cons, List.sum_cons] at *
    omega

theorem over_nonneg (top : Int) (days : List Int) : 0 ≤ over top days := by
  induction days with
  | nil => simp [over]
  | cons d ds ih =>
    simp only [over, List.map_cons, List.sum_cons] at *
    omega

/-- The two ways to put daily and weekly overtime together are the same. -/
theorem methods_agree (day week : Int) (days : List Int) : capped day week days = greater day week days := by
  unfold capped greater
  rw [over_capped]
  omega

theorem over_antitone (a b : Int) (h : a ≤ b) (days : List Int) : over b days ≤ over a days := by
  induction days with
  | nil => simp [over]
  | cons d ds ih =>
    simp only [over, List.map_cons, List.sum_cons] at *
    omega

theorem over_le_total (top : Int) (h : 0 ≤ top) (days : List Int) (hd : ∀ x ∈ days, 0 ≤ x) :
    over top days ≤ total days := by
  induction days with
  | nil => simp [total, over]
  | cons d ds ih =>
    have h1 := hd d (List.mem_cons_self ..)
    have h2 := ih fun x hx => hd x (List.mem_cons_of_mem _ hx)
    simp only [total, over, List.map_cons, List.sum_cons] at *
    omega

/-- A rule that `split` can use: the standard day isn't negative, and double time starts no sooner
than overtime does. -/
def Rule.sound (r : Rule) : Bool :=
  (match r.day with | some d => decide (0 ≤ d) | none => true) &&
  (match r.day, r.double with
    | _, none => true
    | some d, some x => decide (d ≤ x)
    | none, some _ => false)

/-- Every minute worked is paid once: as regular time, at 1.5 times or at double. No time is
negative, so no time that wasn't worked is paid. This holds for any shortening of the week. -/
theorem split_total (r : Rule) (hr : r.sound = true) (short : Int) (days : List Int)
    (hd : ∀ x ∈ days, 0 ≤ x) :
    let s := split r short days
    s.regular + s.half + s.double = total days ∧ 0 ≤ s.regular ∧ 0 ≤ s.half ∧ 0 ≤ s.double := by
  intro s
  have ht : 0 ≤ total days := by
    have := over_le_total 0 (by omega) days hd
    have := over_nonneg 0 days
    omega
  simp only [s, split]
  cases hday : r.day with
  | none =>
    cases hdbl : r.double with
    | none => simp; omega
    | some x => simp [Rule.sound, hday, hdbl] at hr
  | some d =>
    have h0 : 0 ≤ d := by simp [Rule.sound, hday] at hr; exact hr.1
    have := over_nonneg d days
    have := over_le_total d h0 days hd
    cases hdbl : r.double with
    | none => simp [greater]; omega
    | some x =>
      have h3 : d ≤ x := by simp [Rule.sound, hday, hdbl] at hr; exact hr.2
      have := over_nonneg x days
      have := over_antitone d x h3 days
      simp [greater]; omega

/-- Every rule that the oracle gives `split` is sound: each place's rule, each group's, and the
changes for a short month in Alberta and for days of 10 hours in Saskatchewan. -/
theorem rules_sound :
    (∀ p, (rule p).sound = true) ∧ (∀ p, ∀ g ∈ groups p, g.2.1.sound = true) ∧
    (∀ r : Rule, ∀ w, ({ r with week := w } : Rule).sound = r.sound) ∧
    ({ rule .SK with day := some 600 } : Rule).sound = true := by
  refine ⟨fun p => ?_, fun p => ?_, fun r w => rfl, by decide⟩
  · cases p <;> decide
  · cases p <;> decide

theorem pay_mono (a b minutes : Int) (h : a ≤ b) (hm : 0 ≤ minutes) : pay a minutes ≤ pay b minutes := by
  have : a * minutes ≤ b * minutes := Int.mul_le_mul_of_nonneg_right h hm
  simp only [pay, roundDiv]
  omega

/-- The overtime rate is never under the employee's own rate. -/
theorem rate_ge (r : Rule) (own minimum : Int) (h : 0 ≤ own) : own ≤ rate r own minimum := by
  unfold rate roundDiv
  split <;> omega

/-- An employee whose rate is at least the minimum wage is paid at least the minimum wage for regular
time, and overtime at 1.5 times or at double never pays less than regular time would. -/
theorem wage_floor (r : Rule) (own minimum minutes : Int) (h0 : 0 ≤ minimum) (h : minimum ≤ own)
    (hm : 0 ≤ minutes) :
    pay minimum minutes ≤ pay own minutes ∧ pay own minutes ≤ pay (rate r own minimum) minutes ∧
    pay own minutes ≤ pay own minutes 2 := by
  refine ⟨pay_mono _ _ _ h hm, pay_mono _ _ _ (rate_ge r own minimum (by omega)) hm, ?_⟩
  have : 0 ≤ own * minutes := Int.mul_nonneg (by omega) hm
  simp only [pay, roundDiv]
  omega

/-! ## Examples from the governments' pages, in hours -/

def hours (p : Place) (xs : List Int) (holidays : Int := 0) : Int × Int :=
  let r := rule p
  let s := split r (holidays * r.holiday.getD 0) (xs.map (60 * ·))
  (s.half / 60, s.double / 60)

/-- British Columbia: daily, weekly, and both. -/
example : [hours .BC [8, 10, 6, 13], hours .BC [8, 7, 8, 8, 7, 7], hours .BC [6, 10, 4, 14, 8, 8, 4]] =
    [(6, 1), (5, 0), (12, 2)] := by decide
/-- Alberta, weeks 1 of the two examples of banked time. -/
example : [hours .AB [9, 8, 10, 8, 6], hours .AB [11, 11, 10, 12, 10, 7]] = [(3, 0), (17, 0)] := by decide
/-- Manitoba. -/
example : [hours .MB [8, 8, 8, 8, 8, 8], hours .MB [10, 6, 10, 6, 10], hours .MB [7, 6, 8, 7, 7, 8]] =
    [(8, 0), (6, 0), (3, 0)] := by decide
/-- Saskatchewan. -/
example : [hours .SK [4, 8, 10, 8, 8, 8], hours .SK [8, 8, 8, 8, 8, 8]] = [(6, 0), (8, 0)] := by decide
/-- Quebec: 45 hours, 48 hours, and 38 hours in a week with a holiday. -/
example : [hours .QC [9, 9, 9, 9, 9], hours .QC [8, 8, 8, 8, 8, 8], hours .QC [9, 9, 10, 10] 1] =
    [(5, 0), (8, 0), (6, 0)] := by decide
/-- Ontario: Ravi's 53 hours. Yukon: a day of 10 hours, and 36 hours in a week with a holiday. -/
example : [hours .ON [8, 12, 9, 8, 8, 8], hours .YT [8, 8, 8, 10, 6], hours .YT [8, 8, 4, 8, 8] 1] =
    [(9, 0), (2, 0), (4, 0)] := by decide
/-- New Brunswick's overtime rate from April 2026, and Nova Scotia's for $20 an hour. -/
example : (rate (rule .NB) 1590 1590, rate (rule .NS) 2000 1700) = (2385, 3000) := by decide

end Employment.Overtime
