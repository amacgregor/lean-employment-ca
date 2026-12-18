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

/-- Jobs with their own limits, and the weeks that the limit covers. Nova Scotia: the Minimum Wage Order
(General) and the guide to the Code. Alberta: the alberta.ca page on overtime. -/
def groups : Place → List (String × Rule × Nat)
  | .NS => [("minimumRate", { day := none, week := 2880, minimum := true }, 1),
            ("transport", { day := none, week := 5760, minimum := true }, 2),
            ("construction", { day := none, week := 6600 }, 2)]
  | .AB => [("ambulance", { day := some 600, week := 3600, holiday := some 0 }, 1),
            ("irrigation", { day := some 540, week := 3240, holiday := some 0 }, 1),
            ("trucking", { day := some 600, week := 3000, holiday := some 0 }, 1),
            ("taxi", { day := some 600, week := 3600, holiday := some 0 }, 1),
            ("roadConstruction", { day := some 600, week := 2640, holiday := some 0 }, 1)]
  | _ => []

/-- Work on a day off in a week with a holiday not worked: the rate, as `num / 2`. Nunavut section 26,
the Northwest Territories section 23(3), and Yukon section 32. -/
def dayOff : Place → Option Int
  | .NT | .NU => some 4
  | .YT => some 3
  | _ => none

/-- The fewest and the most weeks of an agreement to average hours. Nova Scotia: a fixed cycle, for
which the guide gives no longest length, so 52 is only a limit of the program. Prince Edward Island:
section 25. -/
def averaging : Place → Option (Nat × Nat)
  | .NS => some (2, 52)
  | .PE => some (2, 4)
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

/-- `short` is how much shorter the standard week is. -/
def split (r : Rule) (short : Int) (days : List Int) : Split :=
  let week := r.week - short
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

/-- Every minute is paid once, and double time is never more than the overtime. -/
theorem split_total (p : Place) (short : Int) (days : List Int) :
    let s := split (rule p) short days
    s.regular + s.half + s.double = total days ∧ 0 ≤ s.half ∧ 0 ≤ s.double := by
  have h1 := over_nonneg 720 days
  have h2 := over_nonneg 480 days
  have h3 := over_antitone 480 720 (by omega) days
  cases p <;> simp [split, rule, greater] <;> omega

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
