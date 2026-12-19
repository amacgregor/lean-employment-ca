import Employment.Basic

/-!
# The record of employment

An employer completes a record of employment (ROE) when an employee has an interruption of earnings.
This file has the arithmetic of three blocks: 15A, the total insurable hours; 15B, the total insurable
earnings; and 15C, the insurable earnings of each pay period.

The pay periods are in the order of the form: the first is the final pay period, P.P. 1. A pay period
with no work and no insurable earnings counts as a pay period, with 0.

The numbers of pay periods are in Service Canada's guide, "How to complete the record of employment
form", and not in the regulations. Section 23 of the Employment Insurance Regulations gives the pay
period of each payment, and sections 9.1 to 10.2 give the hours. The table of kinds is Annex 1 of the
guide. The caller decides the hours and the earnings of each pay period.
-/

namespace Employment.Roe

inductive PayType where
  | weekly | biweekly | semimonthly | monthly | thirteen
  deriving DecidableEq, Repr

def payTypes : List (String × PayType) :=
  [("weekly", .weekly), ("biweekly", .biweekly), ("semimonthly", .semimonthly), ("monthly", .monthly),
   ("thirteen", .thirteen)]

/-- The most pay periods for the hours of Block 15A, and for Block 15C of an electronic ROE. -/
def hoursMax : PayType → Nat
  | .weekly => 53 | .biweekly => 27 | .semimonthly => 25 | .monthly => 13 | .thirteen => 14

/-- The most pay periods for the earnings of Block 15B, and for Block 15C of a paper ROE. -/
def earningsMax : PayType → Nat
  | .weekly => 27 | .biweekly => 14 | .semimonthly => 13 | .monthly => 7 | .thirteen => 7

/-- Where a payment goes. `last`: the final pay period. `paid`: the pay period in which it was paid.
`either`: the pay period in which it was paid, or the final one if it was paid because of the separation. -/
inductive Where where
  | last | paid | either
  deriving DecidableEq, Repr

/-- A payment that isn't the regular pay of a pay period. -/
structure Kind where
  name : String
  insurable : Bool
  /-- Whether its hours are insurable. -/
  hours : Bool
  place : Where
  deriving Repr

/-- Annex 1 of the guide. A retiring allowance has severance pay. -/
def kinds : List Kind :=
  [⟨"vacationOnSeparation", true, false, .last⟩,
   ⟨"payInLieu", true, false, .last⟩,
   ⟨"retiringAllowance", false, false, .last⟩,
   ⟨"holidayAfterFinal", true, false, .last⟩,
   ⟨"holidayAfterReturn", true, true, .last⟩,
   ⟨"accumulatedHoliday", true, true, .last⟩,
   ⟨"accumulatedOvertime", true, true, .last⟩,
   ⟨"bonus", true, false, .either⟩,
   ⟨"adjustment", true, false, .either⟩,
   ⟨"premium", true, false, .either⟩,
   ⟨"sickCredits", true, false, .paid⟩]

/-- An insurable amount, and the pay period that it goes to: 0 is P.P. 1. -/
structure Payment where
  period : Nat
  amount : Int
  deriving Repr

def addAt : Nat → Int → List Int → List Int
  | _, _, [] => []
  | 0, a, e :: es => (e + a) :: es
  | i + 1, a, e :: es => e :: addAt i a es

/-- The earnings of each pay period with the payments. Block 15C is the first of them. -/
def allocate : List Int → List Payment → List Int
  | es, [] => es
  | es, p :: ps => allocate (addAt p.period p.amount es) ps

/-- Block 15C. A paper ROE has the pay periods of Block 15B. -/
def blockC (t : PayType) (paper : Bool) (es : List Int) : List Int :=
  es.take (if paper then earningsMax t else hoursMax t)

/-- Block 15B. -/
def blockB (t : PayType) (es : List Int) : Int := (es.take (earningsMax t)).sum

/-- The minutes of Block 15A. `extra` has the minutes of the payments that have insurable hours. -/
def minutesA (t : PayType) (minutes : List Int) (extra : Int) : Int := (minutes.take (hoursMax t)).sum + extra

/-- Section 10.2(b) of the Regulations: a fraction of an hour in the total counts as an hour. -/
def hours (minutes : Int) : Int := (minutes + 59) / 60

/-- The guide's example, Hugo: 7 pay periods of two weeks at $75.00 a day, with two holidays after
the last day at $75.00 each. Block 15C, Block 15B of $4,200.00, and Block 15A of 392 hours. -/
example :
    let es := allocate [37500, 75000, 0, 75000, 75000, 75000, 67500] [⟨0, 7500⟩, ⟨0, 7500⟩]
    (blockC .biweekly false es, blockB .biweekly es,
      hours (minutesA .biweekly [2100, 4200, 0, 4200, 4200, 4200, 3780] 840))
    = ([52500, 75000, 0, 75000, 75000, 75000, 67500], 420000, 392) := by decide

/-! ## Theorems -/

/-- The hours of Block 15A never use fewer pay periods than the earnings of Block 15B. -/
theorem max_le : payTypes.all (fun (_, t) => earningsMax t ≤ hoursMax t) = true := by decide

theorem addAt_length : ∀ (i : Nat) (a : Int) (es : List Int), (addAt i a es).length = es.length
  | 0, _, [] => rfl
  | _ + 1, _, [] => rfl
  | 0, _, _ :: _ => rfl
  | i + 1, a, _ :: es => by simp [addAt, addAt_length i a es]

/-- A payment is counted once, in one pay period. -/
theorem addAt_sum : ∀ (i : Nat) (a : Int) (es : List Int), i < es.length → (addAt i a es).sum = es.sum + a
  | _, _, [], h => by simp at h
  | 0, a, e :: es, _ => by simp only [addAt, List.sum_cons]; omega
  | i + 1, a, e :: es, h => by
    have := addAt_sum i a es (by simpa using h)
    simp only [addAt, List.sum_cons]
    omega

theorem allocate_length : ∀ (ps : List Payment) (es : List Int), (allocate es ps).length = es.length
  | [], _ => rfl
  | p :: ps, es => by simp [allocate, allocate_length ps, addAt_length]

/-- The pay periods with the payments have the earnings and each payment once: nothing is lost and
nothing is counted twice. -/
theorem allocate_sum : ∀ (ps : List Payment) (es : List Int), (∀ p ∈ ps, p.period < es.length) →
    (allocate es ps).sum = es.sum + (ps.map (·.amount)).sum
  | [], _, _ => by simp [allocate]
  | p :: ps, es, h => by
    have h1 := addAt_sum p.period p.amount es (h p List.mem_cons_self)
    have h2 := allocate_sum ps (addAt p.period p.amount es) (by
      intro q hq
      rw [addAt_length]
      exact h q (List.mem_cons_of_mem p hq))
    simp only [allocate, List.map_cons, List.sum_cons]
    omega

/-- For an employment of no more pay periods than the maximum, Block 15B is all the earnings and all
the payments. -/
theorem blockB_all (t : PayType) (es : List Int) (ps : List Payment) (hn : es.length ≤ earningsMax t)
    (h : ∀ p ∈ ps, p.period < es.length) :
    blockB t (allocate es ps) = es.sum + (ps.map (·.amount)).sum := by
  unfold blockB
  rw [List.take_of_length_le (by rw [allocate_length]; exact hn)]
  exact allocate_sum ps es h

/-- Block 15B is the sum of the first pay periods of Block 15C, on paper and on an electronic ROE. -/
theorem blockB_of_blockC (t : PayType) (paper : Bool) (es : List Int) :
    blockB t es = ((blockC t paper es).take (earningsMax t)).sum := by
  unfold blockB blockC
  rw [List.take_take]
  cases paper <;> cases t <;> simp [earningsMax, hoursMax]

/-- A fraction of an hour counts as an hour, and whole hours don't change. -/
theorem hours_ceil (h m : Int) (h0 : 0 ≤ m) (h1 : m < 60) : hours (60 * h + m) = if m = 0 then h else h + 1 := by
  unfold hours
  split <;> omega

end Employment.Roe
