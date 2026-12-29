import Employment.Basic

/-!
# Vacation

After each year of employment an employee has some weeks of vacation, and vacation pay that is a share
of the year's wages. `years` is how many years the employee has completed, with the one just ended.

Nunavut gives three weeks for the years after the first five, so from the sixth. Nova Scotia's Code
says "more than eight years" for both the weeks and the pay. Its guide gives 6% after 7 years.
-/

namespace Employment.Vacation

/-- Years completed, weeks, and the share of wages: `num / den`. -/
structure Step where
  years : Nat
  weeks : Int
  num : Int
  den : Int
  deriving DecidableEq, Repr

def steps : Place → List Step
  | .CA => [⟨0, 2, 4, 100⟩, ⟨5, 3, 6, 100⟩, ⟨10, 4, 8, 100⟩]
  | .AB | .BC | .MB | .ON | .PE => [⟨0, 2, 4, 100⟩, ⟨5, 3, 6, 100⟩]
  | .NB | .NS => [⟨0, 2, 4, 100⟩, ⟨8, 3, 6, 100⟩]
  | .NL => [⟨0, 2, 4, 100⟩, ⟨15, 3, 6, 100⟩]
  | .NT | .NU => [⟨0, 2, 4, 100⟩, ⟨6, 3, 6, 100⟩]
  | .QC => [⟨0, 2, 4, 100⟩, ⟨3, 3, 6, 100⟩]
  | .SK => [⟨0, 3, 3, 52⟩, ⟨10, 4, 4, 52⟩]
  | .YT => [⟨0, 2, 4, 100⟩]

def step (p : Place) (years : Nat) : Step :=
  ((steps p).filter (·.years ≤ years)).getLast?.getD ⟨0, 0, 0, 1⟩

def pay (p : Place) (years : Nat) (wages : Int) : Int :=
  let s := step p years
  roundDiv (wages * s.num) s.den

/-- The parts of the pay of a pay period. `holidayWork` is the pay for time worked on a holiday, and
`reporting` is the pay for reporting to work that is over the pay for the time worked. -/
inductive Part where
  | overtime | holiday | holidayWork | reporting
  deriving DecidableEq, Repr

/-- Whether a part of the pay is in the wages that the vacation pay is a share of. Regular pay always
is. `none` for a part: the law doesn't say. `none` for a place: the law counts vacation pay paid
earlier as wages, or we found no clear rule, so the caller gives the wages.

Manitoba, sections 1(1) and 39(1): not "overtime wages". New Brunswick, section 1: not "public holiday
pay". Nova Scotia, section 2(u): with the pay of sections 37, 40 and 41. Ontario, sections 1(1) and
35.2: "any payment required to be made" under the Act, without vacation pay. Prince Edward Island,
sections 1(w) and 23: not "holiday pay". -/
def base : Place → Option (Part → Option Bool)
  | .MB => some fun | .overtime => some false | _ => some true
  | .NB => some fun | .overtime => some true | .holiday => some false | _ => none
  | .NS => some fun | .reporting => none | _ => some true
  | .ON => some fun _ => some true
  | .PE => some fun | .overtime | .reporting => some true | .holiday => some false | .holidayWork => none
  | _ => none

/-- Saskatchewan, with 9 years and 10. Quebec, with 2 and 3. Ontario: Janice and Quinn. -/
example : [pay .SK 9 2800000, pay .SK 10 2800000, pay .QC 2 2560000, pay .QC 3 4500000, pay .ON 4 1600000,
    pay .ON 7 1600000] = [161538, 215385, 102400, 270000, 64000, 96000] := by decide

/-- A longer service never gives fewer weeks or a smaller share. -/
theorem monotone : places.all (fun (_, p) => (steps p).head?.all (·.years == 0) &&
    ((steps p).zip (steps p).tail).all fun (a, b) =>
      a.years < b.years && decide (a.weeks < b.weeks) && decide (a.num * b.den < b.num * a.den)) = true := by decide

/-- Every week of vacation is paid at least 1/52 of the year's wages. -/
theorem week_share : places.all (fun (_, p) => (steps p).all fun s =>
    decide (s.den * s.weeks ≤ 52 * s.num)) = true := by decide

/-- More years of employment never give fewer weeks of vacation or a smaller share of wages. This is
`monotone` for what `step` reads from the table. -/
theorem step_monotone (p : Place) (a b : Nat) (h : a ≤ b) :
    (step p a).weeks ≤ (step p b).weeks ∧
      (step p a).num * (step p b).den ≤ (step p b).num * (step p a).den := by
  cases p <;> simp only [step, steps, List.filter] <;> (repeat' split) <;> simp_all <;> omega

/-- Each week of vacation is paid at least 1/52 of the year's wages, less under half a cent of
rounding. This is `week_share` for what `pay` gives. -/
theorem pay_week_share (p : Place) (years : Nat) (wages : Int) (hw : 0 ≤ wages) :
    (step p years).weeks * wages ≤ 52 * Vacation.pay p years wages + 26 := by
  cases p <;> simp only [Vacation.pay, step, steps, List.filter, roundDiv] <;> (repeat' split) <;> simp_all <;> omega

end Employment.Vacation
