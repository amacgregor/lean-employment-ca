import Employment.Overtime

/-!
# Holiday pay

What an employee is paid for a general, public or statutory holiday.

* Federal, Quebec, Ontario, Prince Edward Island: a twentieth of the wages in the 4 weeks before the week of the holiday, or with
  commissions a sixtieth of those in the 12 weeks before (federal and Quebec). Not overtime. Ontario
  adds the vacation pay that is payable for those weeks.
* Yukon: a normal day's pay, or 10% of the wages in the 2 weeks before the week of the holiday, for an
  employee with irregular hours or fewer than the standard hours. Not vacation pay (section 30(2)).
* Saskatchewan: 5% of the wages in the 28 days before. Not overtime. It is also a twentieth.
* Manitoba: a normal day's pay, or 5% of the wages in the 4 weeks before if hours vary. Not overtime.
* British Columbia: the wages in the 30 days before, divided by the days worked. Not overtime.
* Alberta: the wages in the 4 weeks before, divided by the days worked. Not overtime.
* New Brunswick, Nova Scotia, Nunavut, the Northwest Territories, and Newfoundland and Labrador: a
  normal day's pay, or an average
  day's if hours vary. The average is over the 30 days before, or 4 weeks in the territories and 3 weeks in
  Newfoundland and Labrador.

An employee who works on the holiday has 1.5 times their rate too. In Quebec it is their rate, with no
premium (section 63). In Newfoundland and Labrador it is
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
  | .CA | .ON | .PE | .QC | .SK => .share
  | .AB | .BC => .average
  | .MB | .YT => .normalOrShare
  | .NB | .NL | .NS | .NT | .NU => .normalOrAverage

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
  | .NT | .NU => some (30, "days worked in the 12 months before")
  | .YT => some (30, "days of employment")
  | .CA | .MB | .ON | .PE | .QC | .SK => none

/-- Whether an absence on the working day before or after, with no good reason, loses the holiday. In
Prince Edward Island only an absence on both does. -/
def shifts : Place → Bool
  | .AB | .MB | .NB | .NL | .NS | .NT | .NU | .ON | .QC | .YT => true
  | .BC | .CA | .PE | .SK => false

/-- How many days' wages the share is a part of: 60 with commissions, 10 for Yukon's tenth, and 20
otherwise. -/
def shareDays (commission tenth : Bool) : Int := if commission then 60 else if tenth then 10 else 20

/-- What the employee is paid for a holiday not worked. -/
def share (wages : Int) (commission : Bool) (tenth : Bool := false) : Int :=
  roundDiv wages (shareDays commission tenth)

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
  -- Quebec, section 63 of the Act: the wages for the work done, and the holiday pay.
  | .QC => ⟨holiday, pay rate minutes⟩
  | _ => ⟨holiday, pay rate minutes 3 2⟩

/-! ## Examples from the governments' pages -/

/-- Quebec: regular hours, hours that vary, and two weeks of work. -/
example : [share 288000 false, share 239200 false, share 172000 false] = [14400, 11960, 8600] := by decide
/-- Saskatchewan: three weeks of $600, a week of vacation and $1,000 of commissions. Manitoba: $1,200. -/
example : [share 340000 false, share 120000 false] = [17000, 6000] := by decide
/-- Alberta: both periods of one example, and work on July 1 for 8 hours at $25. -/
example : [average 100000 10, average 150000 10, average 400000 20] = [10000, 15000, 20000] := by decide
example : let w := worked .AB 20000 2500 480; w.holiday + w.worked = 50000 := by decide
/-- Ontario: Iryna, Brock, Tegan, Bertie and Zoe. Yukon: 53 hours at $20 in two weeks. -/
example : [share 240000 false, share 320000 false, share 149760 false, share 156000 false, share 84000 false,
    share 106000 false true] = [12000, 16000, 7488, 7800, 4200, 10600] := by decide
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

/-- Holiday pay by share is never more than a day's wages, for an employee who earned at most `day` on
each day and worked at most the days that the share is a part of: 20 in four weeks, 10 in two weeks in
Yukon, or 60 in twelve weeks with commissions. -/
theorem share_le (wages day : Int) (commission tenth : Bool) (h : wages ≤ shareDays commission tenth * day) :
    share wages commission tenth ≤ day := by
  simp only [share, shareDays, roundDiv] at *
  cases commission <;> cases tenth <;> simp at * <;> omega

/-- Holiday pay by average is never more than the best day's wages. -/
theorem average_le (wages days day : Int) (hd : 0 < days) (h : wages ≤ days * day) : average wages days ≤ day := by
  have h2 : 2 * wages + days < (day + 1) * (2 * days) := by
    have : (day + 1) * (2 * days) = 2 * (days * day) + 2 * days := by
      rw [Int.add_mul, Int.mul_comm day, Int.mul_assoc]; omega
    omega
  have := Int.ediv_lt_of_lt_mul (by omega : (0 : Int) < 2 * days) h2
  simp only [average, roundDiv]
  omega

/-- A twentieth of four weeks' wages is a fifth of an average week. -/
theorem share_week (week : Int) : share (4 * (5 * week)) false false = week := by
  simp only [share, shareDays, roundDiv]
  simp
  omega

end Employment.Holiday
