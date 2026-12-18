import Employment.Overtime

/-!
# Holiday pay

What an employee is paid for a general, public or statutory holiday.

* Federal, Quebec: a twentieth of the wages in the 4 weeks before the week of the holiday, or with
  commissions a sixtieth of those in the 12 weeks before. Not overtime.
* Saskatchewan: 5% of the wages in the 28 days before. Not overtime. It is also a twentieth.
* Manitoba: a normal day's pay, or 5% of the wages in the 4 weeks before if hours vary. Not overtime.
* British Columbia: the wages in the 30 days before, divided by the days worked. Not overtime.
* Alberta: the wages in the 4 weeks before, divided by the days worked. Not overtime.
* New Brunswick, Nova Scotia, Nunavut, and Newfoundland and Labrador: a normal day's pay, or an average
  day's if hours vary. The average is over the 30 days before, or 4 weeks in Nunavut and 3 weeks in
  Newfoundland and Labrador.

An employee who works on the holiday has 1.5 times their rate too. In Newfoundland and Labrador it is
twice the day's wages, or a normal day's pay and the hours worked if they worked less than that.

Not covered: another day off instead, continuous operations, and construction.
-/

namespace Employment.Holiday

inductive Method where
  /-- A share of the wages. -/
  | share
  /-- The wages divided by the days. -/
  | average
  /-- A normal day's pay, or one of the above if hours vary. -/
  | normalOrShare
  | normalOrAverage
  deriving DecidableEq, Repr

def method : Place → Method
  | .CA | .QC | .SK => .share
  | .AB | .BC => .average
  | .MB => .normalOrShare
  | .NB | .NL | .NS | .NU => .normalOrAverage

/-- Whether commissions have their own rule: a sixtieth of the wages in 12 weeks. -/
def commissions : Place → Bool
  | .CA | .QC => true
  | _ => false

/-- How long an employee must have worked to qualify, and what is counted. -/
def service : Place → Option (Int × String)
  | .AB => some (30, "days worked in the 12 months before")
  | .BC => some (15, "days with wages in the 30 days before, after 30 days of employment")
  | .NB => some (90, "days of employment in the 12 months before")
  | .NL => some (30, "days of employment")
  | .NS => some (15, "days with pay in the 30 days before")
  | .NU => some (30, "days worked in the 12 months before")
  | .CA | .MB | .QC | .SK => none

/-- Whether an absence on the working day before or after, with no good reason, loses the holiday. -/
def shifts : Place → Bool
  | .AB | .MB | .NB | .NL | .NS | .NU | .QC => true
  | .BC | .CA | .SK => false

/-- What the employee is paid for a holiday not worked. -/
def share (wages : Int) (commission : Bool) : Int := roundDiv wages (if commission then 60 else 20)

def average (wages days : Int) : Int := roundDiv wages days

/-- What is paid for work on the holiday, on top of the holiday pay. In Newfoundland and Labrador the
holiday pay is then at least the day's wages. -/
structure Worked where
  holiday : Int
  worked : Int

def worked (p : Place) (holiday rate minutes : Int) : Worked :=
  match p with
  | .NL => ⟨max holiday (pay rate minutes), pay rate minutes⟩
  | .BC => ⟨holiday, pay rate (min minutes 720) 3 2 + pay rate (max 0 (minutes - 720)) 2⟩
  | _ => ⟨holiday, pay rate minutes 3 2⟩

/-! ## Examples from the governments' pages -/

/-- Quebec: regular hours, hours that vary, and two weeks of work. -/
example : [share 288000 false, share 239200 false, share 172000 false] = [14400, 11960, 8600] := by decide
/-- Saskatchewan: three weeks of $600, a week of vacation and $1,000 of commissions. Manitoba: $1,200. -/
example : [share 340000 false, share 120000 false] = [17000, 6000] := by decide
/-- Alberta: both periods of one example, and work on July 1 for 8 hours at $25. -/
example : [average 100000 10, average 150000 10, average 400000 20] = [10000, 15000, 20000] := by decide
example : let w := worked .AB 20000 2500 480; w.holiday + w.worked = 50000 := by decide
/-- Nova Scotia: commissions over 17 days. -/
example : average 204000 17 = 12000 := by decide

/-! ## Theorems -/

theorem pay_nonneg (rate minutes : Int) (hr : 0 ≤ rate) (hm : 0 ≤ minutes) : 0 ≤ pay rate minutes := by
  have : 0 ≤ rate * minutes := Int.mul_nonneg hr hm
  simp only [pay, roundDiv]
  omega

/-- Work on a holiday in Newfoundland and Labrador is paid at least twice, and never less than a normal
day's pay and the hours worked. -/
theorem newfoundland (holiday rate minutes : Int) :
    let w := worked .NL holiday rate minutes
    2 * pay rate minutes ≤ w.holiday + w.worked ∧ holiday + pay rate minutes ≤ w.holiday + w.worked := by
  simp only [worked]
  omega

/-- A twentieth of four weeks' wages is a fifth of an average week. -/
theorem share_week (week : Int) : share (4 * (5 * week)) false = week := by
  simp only [share, roundDiv]
  simp
  omega

end Employment.Holiday
