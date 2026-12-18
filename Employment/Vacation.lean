import Employment.Basic

/-!
# Vacation

After each year of employment an employee has some weeks of vacation, and vacation pay that is a share
of the year's wages. `years` is how many years the employee has completed, with the one just ended.

Nunavut gives three weeks for the years after the first five, so from the sixth. Nova Scotia's Code
says "more than eight years" for both the weeks and the pay. Its guide gives 6% after 7 years.
Yukon has no steps: we haven't read its rule.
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
  | .YT => []

def step (p : Place) (years : Nat) : Step :=
  ((steps p).filter (·.years ≤ years)).getLast?.getD ⟨0, 0, 0, 1⟩

def pay (p : Place) (years : Nat) (wages : Int) : Int :=
  let s := step p years
  roundDiv (wages * s.num) s.den

/-- Saskatchewan, with 9 years and 10. Quebec, with 2 and 3. Ontario: Janice and Quinn. -/
example : [pay .SK 9 2800000, pay .SK 10 2800000, pay .QC 2 2560000, pay .QC 3 4500000, pay .ON 4 1600000,
    pay .ON 7 1600000] = [161538, 215385, 102400, 270000, 64000, 96000] := by decide

/-- A longer service never gives fewer weeks or a smaller share. -/
theorem monotone : places.all (fun (_, p) => (steps p).head?.all (·.years == 0) &&
    ((steps p).zip (steps p).tail).all fun (a, b) =>
      a.years < b.years && decide (a.weeks < b.weeks) && decide (a.num * b.den < b.num * a.den)) = true := by decide

/-- Every week of vacation is paid at least 2% of the year's wages, which is more than 1/52. -/
theorem week_share : places.all (fun (_, p) => (steps p).all fun s =>
    decide (s.den * s.weeks ≤ 52 * s.num)) = true := by decide

end Employment.Vacation
