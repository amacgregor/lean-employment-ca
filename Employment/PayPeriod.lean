import Employment.Overtime

/-!
# A pay period

The gross pay of a pay period is the sum of its parts: the pay of each week, the pay for each holiday,
the pay for reporting to work, and the vacation pay. Each part has its own rule in another file. This
file adds the parts, and proves that no time is paid twice.

The pay for reporting to work is a least pay for a day. The time worked on that day is in the week.
Thus the pay period adds only `topUp`: what the least pay is over the pay for the time worked.

The time worked on a holiday isn't in the week. The pay for the holiday has it.
-/

namespace Employment.PayPeriod

/-- What the pay for reporting to work is over the pay for the time worked. -/
def topUp (reporting own : Int) : Int := max 0 (reporting - own)

/-- The parts of a pay period, in cents. `reporting` has the amount of `topUp` for each day. -/
structure Parts where
  weeks : List Int
  holidays : List Int
  reporting : List Int
  vacation : Int
  deriving Repr

def gross (p : Parts) : Int := p.weeks.sum + p.holidays.sum + p.reporting.sum + p.vacation

/-- The parts of two pay periods together. -/
def Parts.add (p q : Parts) : Parts :=
  ⟨p.weeks ++ q.weeks, p.holidays ++ q.holidays, p.reporting ++ q.reporting, p.vacation + q.vacation⟩

/-- The pay of a week. -/
def week (r : Overtime.Rule) (own minimum : Int) (s : Overtime.Split) : Int :=
  pay own s.regular + pay (Overtime.rate r own minimum) s.half + pay own s.double 2

/-- The wages of a week that the vacation pay is on. `regular` is the pay for the regular time. Where
overtime pay isn't in those wages, all the pay for the overtime is left out, and not only the premium. -/
def weekBase (overtime : Bool) (weekPay regular : Int) : Int := if overtime then weekPay else regular

/-- A week of 44 hours at $20.00 with 4 hours of overtime, a holiday of $160.00, a day of 1 hour with a
least pay of 3 hours, and vacation pay of 4% of $1,160.00. -/
example : gross ⟨[week (Overtime.rule .ON) 2000 0 ⟨2640, 240, 0⟩], [16000], [topUp (pay 2000 180) (pay 2000 60)], 4640⟩
    = 124640 := by decide

/-! ## Theorems -/

/-- The day is paid once: the pay for the time worked and the top-up give the greater of the two. -/
theorem topUp_once (reporting own : Int) : own + topUp reporting own = max own reporting := by
  unfold topUp
  omega

/-- The wages that the vacation pay is on are never more than the pay of the week. -/
theorem weekBase_le (overtime : Bool) (weekPay regular : Int) (h : regular ≤ weekPay) :
    weekBase overtime weekPay regular ≤ weekPay := by
  unfold weekBase
  split <;> omega

theorem topUp_nonneg (reporting own : Int) : 0 ≤ topUp reporting own := by
  unfold topUp
  omega

/-- A pay period that is cut in two has the same pay. -/
theorem gross_add (p q : Parts) : gross (p.add q) = gross p + gross q := by
  simp only [gross, Parts.add, List.sum_append]
  omega

theorem sum_nonneg : ∀ xs : List Int, (∀ x ∈ xs, 0 ≤ x) → 0 ≤ xs.sum
  | [], _ => by simp
  | x :: xs, h => by
    have := sum_nonneg xs fun y hy => h y (List.mem_cons_of_mem x hy)
    have := h x List.mem_cons_self
    simp only [List.sum_cons]
    omega

/-- The other parts never make the pay less than the pay of the weeks. -/
theorem gross_ge_weeks (p : Parts) (hh : ∀ x ∈ p.holidays, 0 ≤ x) (hr : ∀ x ∈ p.reporting, 0 ≤ x)
    (hv : 0 ≤ p.vacation) : p.weeks.sum ≤ gross p := by
  have := sum_nonneg _ hh
  have := sum_nonneg _ hr
  unfold gross
  omega

/-- An employee whose rate is at least the minimum wage has at least the minimum wage for all the time
of the week. Each part of the week is rounded to a cent, so the sum can be a cent under. -/
theorem week_floor (r : Overtime.Rule) (own minimum : Int) (s : Overtime.Split) (h0 : 0 ≤ minimum)
    (h : minimum ≤ own) (hr : 0 ≤ s.regular) (hh : 0 ≤ s.half) (hd : 0 ≤ s.double) :
    pay minimum (s.regular + s.half + s.double) ≤ week r own minimum s + 1 := by
  have h1 : minimum * s.regular ≤ own * s.regular := Int.mul_le_mul_of_nonneg_right h hr
  have h2 : minimum * s.half ≤ Overtime.rate r own minimum * s.half :=
    Int.mul_le_mul_of_nonneg_right (Int.le_trans h (Overtime.rate_ge r own minimum (by omega))) hh
  have h3 : minimum * s.double ≤ own * s.double := Int.mul_le_mul_of_nonneg_right h hd
  have h4 : 0 ≤ own * s.double := Int.mul_nonneg (by omega) hd
  have h5 : minimum * (s.regular + s.half + s.double) = minimum * s.regular + minimum * s.half + minimum * s.double := by
    simp only [Int.mul_add]
  simp only [week, pay, roundDiv, h5]
  omega

theorem sum_le : ∀ ws : List (Int × Int), (∀ w ∈ ws, w.1 ≤ w.2) → (ws.map (·.1)).sum ≤ (ws.map (·.2)).sum
  | [], _ => by simp
  | w :: ws, h => by
    have := sum_le ws fun y hy => h y (List.mem_cons_of_mem w hy)
    have := h w List.mem_cons_self
    simp only [List.map_cons, List.sum_cons]
    omega

/-- `weeks` has a floor and the pay for each week. If each week has at least its floor, the pay period
has at least the sum of the floors. -/
theorem gross_floor (weeks : List (Int × Int)) (holidays reporting : List Int) (vacation : Int)
    (hw : ∀ w ∈ weeks, w.1 ≤ w.2) (hh : ∀ x ∈ holidays, 0 ≤ x) (hr : ∀ x ∈ reporting, 0 ≤ x) (hv : 0 ≤ vacation) :
    (weeks.map (·.1)).sum ≤ gross ⟨weeks.map (·.2), holidays, reporting, vacation⟩ := by
  have h := gross_ge_weeks ⟨weeks.map (·.2), holidays, reporting, vacation⟩ hh hr hv
  have := sum_le weeks hw
  simp only at h
  omega

end Employment.PayPeriod
