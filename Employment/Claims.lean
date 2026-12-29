import Employment.MinimumWage
import Employment.Overtime
import Employment.Holiday
import Employment.Vacation
import Employment.Termination
import Employment.PayPeriod
import Employment.Roe

/-!
# What the README says Lean proves

Each claim in the README's "What is proved" section is here, stated in Lean. The README cites these
names, and `scripts/readiness.py --check` makes sure that it does. Each statement is written out, so
a change to a theorem that makes it prove less stops this file from building.

Where the oracle uses a function, the claim is about that function. Where a claim is about a table or
about parts that are already worked out, its doc comment says so.
-/

namespace Employment.Claims

open Employment

/-- The two ways that governments describe daily and weekly overtime give the same minutes: "the
greater of the daily and weekly totals", and "daily overtime, then weekly overtime on the first 8
hours of each day". The oracle uses the first. -/
theorem overtime_methods_agree (day week : Int) (days : List Int) :
    Overtime.capped day week days = Overtime.greater day week days :=
  Overtime.methods_agree day week days

/-- Every minute worked is paid once, as regular time, at 1.5 times or at double, and no time is
negative. This holds for every rule that the oracle passes to `Overtime.split`, and for any holidays
and vacation that shorten the week. -/
theorem every_minute_once (r : Overtime.Rule) (hr : r.sound = true) (short : Int) (days : List Int)
    (hd : ∀ x ∈ days, 0 ≤ x) :
    let s := Overtime.split r short days
    s.regular + s.half + s.double = Overtime.total days ∧ 0 ≤ s.regular ∧ 0 ≤ s.half ∧ 0 ≤ s.double :=
  Overtime.split_total r hr short days hd

/-- The rules that the oracle passes to `Overtime.split` meet the condition of `every_minute_once`:
each place's rule, each group's, Alberta's short month and Saskatchewan's days of 10 hours. -/
theorem oracle_rules_sound :
    (∀ p, (Overtime.rule p).sound = true) ∧ (∀ p, ∀ g ∈ Overtime.groups p, g.2.1.sound = true) ∧
    (∀ r : Overtime.Rule, ∀ w, ({ r with week := w } : Overtime.Rule).sound = r.sound) ∧
    ({ Overtime.rule .SK with day := some 600 } : Overtime.Rule).sound = true :=
  Overtime.rules_sound

/-- An employee whose rate is at least the minimum wage is paid at least the minimum wage for regular
time, and time at 1.5 times or at double never pays less than regular time would. -/
theorem overtime_wage_floor (r : Overtime.Rule) (own minimum minutes : Int) (h0 : 0 ≤ minimum)
    (h : minimum ≤ own) (hm : 0 ≤ minutes) :
    pay minimum minutes ≤ pay own minutes ∧ pay own minutes ≤ pay (Overtime.rate r own minimum) minutes ∧
      pay own minutes ≤ pay own minutes 2 :=
  Overtime.wage_floor r own minimum minutes h0 h hm

/-- A week at one rate that isn't under the minimum wage pays at least the minimum wage for all its
time, less a cent of rounding at most. This is the oracle's week: `Overtime.split`, with any time
worked on a day off added at 1.5 times or at double, paid by `PayPeriod.week`. It doesn't cover
Ontario's weeks at several rates, or British Columbia's week with a holiday worked. -/
theorem week_pays_minimum (r : Overtime.Rule) (hr : r.sound = true) (short : Int) (days : List Int)
    (hd : ∀ x ∈ days, 0 ≤ x) (off : Int) (ho : 0 ≤ off) (toDouble : Bool) (own minimum : Int)
    (h0 : 0 ≤ minimum) (h : minimum ≤ own) :
    let s := Overtime.split r short days
    let s : Overtime.Split :=
      if toDouble then { s with double := s.double + off } else { s with half := s.half + off }
    pay minimum (Overtime.total days + off) ≤ PayPeriod.week r own minimum s + 1 := by
  have h1 := Overtime.split_total r hr short days hd
  simp only at h1 ⊢
  generalize Overtime.split r short days = sp at h1 ⊢
  obtain ⟨hsum, hreg, hhalf, hdbl⟩ := h1
  cases toDouble
  · have e : Overtime.total days + off = sp.regular + (sp.half + off) + sp.double := by omega
    rw [e]
    exact PayPeriod.week_floor r own minimum { sp with half := sp.half + off } h0 h hreg (by simp; omega) hdbl
  · have e : Overtime.total days + off = sp.regular + sp.half + (sp.double + off) := by omega
    rw [e]
    exact PayPeriod.week_floor r own minimum { sp with double := sp.double + off } h0 h hreg hhalf
      (by simp; omega)

/-- Holiday pay by share is never more than a day's wages, for an employee who earned at most `day`
on each day and worked at most the days that the share is a part of: 20 in four weeks, 10 in two weeks
in Yukon, or 60 in twelve weeks with commissions. -/
theorem holiday_share_le (wages day : Int) (commission tenth : Bool)
    (h : wages ≤ Holiday.shareDays commission tenth * day) :
    Holiday.share wages commission tenth ≤ day :=
  Holiday.share_le wages day commission tenth h

/-- Holiday pay by average is never more than the best day's wages. -/
theorem holiday_average_le (wages days day : Int) (hd : 0 < days) (h : wages ≤ days * day) :
    Holiday.average wages days ≤ day :=
  Holiday.average_le wages days day hd h

/-- Work on a holiday in Newfoundland and Labrador is paid at least twice the wages for the hours, and
never less than a normal day's pay and the hours worked. -/
theorem newfoundland_holiday_work (holiday rate minutes : Int) :
    let w := Holiday.worked .NL holiday rate minutes
    2 * pay rate minutes ≤ w.holiday + w.worked ∧ holiday + pay rate minutes ≤ w.holiday + w.worked :=
  Holiday.newfoundland holiday rate minutes

/-- The minimum wages on file are in date order and never go down. This is the table that
`MinimumWage.rate` reads. -/
theorem minimum_wage_increasing : places.all (fun (_, p) =>
    let xs := (MinimumWage.row p).rates
    (xs.zip xs.tail).all (fun (a, b) => a.1 < b.1 && decide (a.2.getD 0 ≤ b.2.getD 10000))) = true :=
  MinimumWage.increasing

/-- More years of employment never give fewer weeks of vacation or a smaller share of wages. -/
theorem vacation_monotone (p : Place) (a b : Nat) (h : a ≤ b) :
    (Vacation.step p a).weeks ≤ (Vacation.step p b).weeks ∧
      (Vacation.step p a).num * (Vacation.step p b).den ≤ (Vacation.step p b).num * (Vacation.step p a).den :=
  Vacation.step_monotone p a b h

/-- Each week of vacation is paid at least 1/52 of the year's wages, less under half a cent of
rounding. -/
theorem vacation_week_share (p : Place) (years : Nat) (wages : Int) (hw : 0 ≤ wages) :
    (Vacation.step p years).weeks * wages ≤ 52 * Vacation.pay p years wages + 26 :=
  Vacation.pay_week_share p years wages hw

/-- In every notice table, each step has a longer notice than the one before, and no notice is more
than 8 weeks. This is about the tables. `notice_monotone` is about the notice that the oracle reads
from them. -/
theorem notice_tables_ordered : places.all (fun (_, p) =>
    [Termination.employer p, Termination.employee p].all fun t =>
      Termination.ordered t && t.all (fun s => 1 ≤ s.weeks && s.weeks ≤ 8 &&
        (s.bound.unit == .months || s.bound.n ≤ 365))) = true :=
  Termination.monotone

/-- A longer employment never has a shorter notice, from the employer or the employee. This is about
`Termination.weeks`, which the oracle calls, on every place's tables. In the first year, where the
law counts days, the longer employment has at least as many days. -/
theorem notice_monotone (p : Place) (s1 s2 : Termination.Service) (o1 o2 : Option Nat)
    (hk : s1.key ≤ s2.key) (hy : s1.years ≤ s2.years)
    (hd : ∀ a, o1 = some a → s2.years = 0 → ∃ c, o2 = some c ∧ a ≤ c) (w1 w2 : Nat) :
    (Termination.weeks (Termination.employer p) s1 o1 = some w1 →
      Termination.weeks (Termination.employer p) s2 o2 = some w2 → w1 ≤ w2) ∧
    (Termination.weeks (Termination.employee p) s1 o1 = some w1 →
      Termination.weeks (Termination.employee p) s2 o2 = some w2 → w1 ≤ w2) :=
  Termination.notice_monotone p s1 s2 o1 o2 hk hy hd w1 w2

/-- Ontario's severance pay is never more than 26 weeks of wages. -/
theorem severance_cap (w : Int) (y m : Nat) : Termination.severance w y m ≤ 26 * w :=
  Termination.severance_cap w y m

/-- On a record of employment, each payment is counted once, in one pay period. -/
theorem roe_each_payment_once (ps : List Roe.Payment) (es : List Int) (h : ∀ p ∈ ps, p.period < es.length) :
    (Roe.allocate es ps).sum = es.sum + (ps.map (·.amount)).sum :=
  Roe.allocate_sum ps es h

/-- Block 15B is the sum of the first pay periods of Block 15C. -/
theorem roe_block_b (t : Roe.PayType) (paper : Bool) (es : List Int) :
    Roe.blockB t es = ((Roe.blockC t paper es).take (Roe.earningsMax t)).sum :=
  Roe.blockB_of_blockC t paper es

/-- A day with pay for reporting to work is paid once: the pay for the time worked and the top-up
give the greater of the two. This assumes that the time worked that day is in its week, paid at the
same rate. -/
theorem reporting_paid_once (reporting own : Int) :
    own + PayPeriod.topUp reporting own = max own reporting :=
  PayPeriod.topUp_once reporting own

/-- The parts of a pay period add up: the parts of two pay periods together have the gross pay of
both. This is about parts that are already worked out. The oracle works out vacation pay again on all
the wages of a pay period, rounded to the cent, so a pay period cut in two can differ by a cent. -/
theorem pay_period_parts_add (p q : PayPeriod.Parts) :
    PayPeriod.gross (p.add q) = PayPeriod.gross p + PayPeriod.gross q :=
  PayPeriod.gross_add p q

end Employment.Claims
