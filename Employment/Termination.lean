import Employment.Basic

/-!
# Termination

An employer who ends an employment gives written notice, or pays the wages of the notice. The length of
the notice goes up with the length of the employment. Some laws also make the employee give notice.
The federal Code and Ontario's Act also have severance pay.

The laws count the employment in days, in months and in years, and some say "more than" where others
say "or more". So the service is `years`, `months` and `days`: 2 years, 3 months and 5 days. Where a
law counts days, and the employee has less than a year, the caller also gives the count of days.

The rules don't decide who has no notice: an employee dismissed for cause, on a fixed term, in
construction, on a temporary layoff, and the other cases that each law lists.

* Quebec: the Act says "one year to five years" and "five years to ten years". The CNESST gives four
  weeks at five years, and so do the rules.
* Newfoundland and Labrador: the Act has no notice for a contract of less than 30 days, and its table
  starts at 3 months. The rules give no notice before 3 months, as the guide does.
* The Northwest Territories and Nunavut give a week for each year after two. The Acts don't say that
  the year must be complete. The guides say so, and so do the rules.
* Nova Scotia: with 10 years or more, section 71 lets an employer dismiss only for just cause. The 8
  weeks are for a layoff, and for a job that ends.
-/

namespace Employment.Termination

structure Service where
  years : Nat
  months : Nat := 0
  days : Nat := 0
  deriving DecidableEq, Repr

/-- Orders two lengths of service. `months` is under 12 and `days` under 32. -/
def Service.key (s : Service) : Nat := (s.years * 12 + s.months) * 32 + s.days

inductive Unit where
  | days | months
  deriving DecidableEq, Repr

/-- A length of employment: `n` days or months. `after`: the law says "more than" or "after". -/
structure Bound where
  unit : Unit
  n : Nat
  after : Bool := false
  deriving DecidableEq, Repr

structure Step where
  bound : Bound
  weeks : Nat
  deriving DecidableEq, Repr

def mo (n weeks : Nat) : Step := ⟨⟨.months, n, false⟩, weeks⟩
def yr (n weeks : Nat) : Step := ⟨⟨.months, 12 * n, false⟩, weeks⟩
def moAfter (n weeks : Nat) : Step := ⟨⟨.months, n, true⟩, weeks⟩
def yrAfter (n weeks : Nat) : Step := ⟨⟨.months, 12 * n, true⟩, weeks⟩
def days (n weeks : Nat) (after : Bool := false) : Step := ⟨⟨.days, n, after⟩, weeks⟩

/-- A week for each year from `a` to `b`: `a` weeks at `a` years. -/
def each (a b : Nat) (step : Nat → Nat → Step := yr) : List Step :=
  (List.range (b + 1 - a)).map fun i => step (a + i) (a + i)

/-- The notice that the employer gives. -/
def employer : Place → List Step
  -- Canada Labour Code, section 230(1.1).
  | .CA => mo 3 2 :: each 3 8
  -- Employment Standards Code, section 56, and 55(2)(b): none with 90 days or less.
  | .AB => [days 90 1 true, yr 2 2, yr 4 4, yr 6 5, yr 8 6, yr 10 8]
  -- Employment Standards Act, section 63: "after" 3 months, 12 months, 3 years and each more year.
  | .BC => moAfter 3 1 :: moAfter 12 2 :: each 3 8 yrAfter
  -- Employment Standards Code, sections 61(2) and 62(1)(a).
  | .MB => [days 30 1, yr 1 2, yr 3 4, yr 5 6, yr 10 8]
  -- Employment Standards Act, section 30(1).
  | .NB => [mo 6 2, yr 5 4]
  -- Labour Standards Act, section 55(1).
  | .NL => [mo 3 1, yr 2 2, yr 5 3, yr 10 4, yr 15 6]
  -- Labour Standards Code, sections 72(1) and 72(3)(a).
  | .NS => [mo 3 1, yr 2 2, yr 5 4, yr 10 8]
  -- Employment Standards Act, sections 37(1) and 38(2).
  | .NT => days 90 2 :: each 3 8
  -- Labour Standards Act, section 14.03.
  | .NU => days 90 2 :: each 3 8
  -- Employment Standards Act, 2000, sections 54 and 57.
  | .ON => mo 3 1 :: yr 1 2 :: each 3 8
  -- Employment Standards Act, section 59(1).
  | .PE => [days 90 1, yr 1 2, yr 5 4, yr 10 6, yr 15 8]
  -- Act respecting labour standards, sections 82 and 82.1.
  | .QC => [mo 3 1, yr 1 2, yr 5 4, yr 10 8]
  -- Saskatchewan Employment Act, section 2-60(1): "more than" 13 weeks, 1, 3, 5 and 10 years.
  | .SK => [days 91 1 true, yrAfter 1 2, yrAfter 3 4, yrAfter 5 6, yrAfter 10 8]
  -- Employment Standards Act, section 50(1).
  | .YT => mo 6 1 :: yr 1 2 :: each 3 8

/-- The notice that the employee gives. Empty where the law asks for none. -/
def employee : Place → List Step
  -- Section 58(1).
  | .AB => [days 90 1 true, yr 2 2]
  -- Section 62.1(1).
  | .MB => [days 30 1, yr 1 2]
  -- Section 55(1): the same table as the employer's.
  | .NL => employer .NL
  -- Section 73(1).
  | .NS => [mo 3 1, yr 2 2]
  -- Section 60(1).
  | .PE => [mo 6 1, yr 5 2]
  -- Section 2-63(1): "at least" 13 weeks.
  | .SK => [days 91 2]
  -- Section 50(2).
  | .YT => [mo 6 1, yr 2 2, yr 4 3, yr 6 4]
  | _ => []

/-- Whether the service reaches a bound. `none`: the law counts days, the employee has less than a
year, and the caller didn't give the days. -/
def met (b : Bound) (s : Service) (total : Option Nat) : Option Bool :=
  match b.unit with
  | .months => some (if b.after then b.n * 32 < s.key else b.n * 32 ≤ s.key)
  | .days => if 1 ≤ s.years then some true else total.map fun d => if b.after then b.n < d else b.n ≤ d

/-- The weeks of notice: those of the last step that the service reaches. -/
def weeks (steps : List Step) (s : Service) (total : Option Nat := none) : Option Nat :=
  steps.foldl (fun acc st => match acc, met st.bound s total with
    | some w, some reached => some (if reached then st.weeks else w)
    | _, _ => none) (some 0)

/-- The wages of some weeks of notice, from the wages of the weeks that the law names. -/
def average (wages : List Int) (weeks : Nat) : Int := roundDiv (wages.sum * weeks) wages.length

/-- Federal severance pay, section 235(1): 2 days of wages for each completed year, and at least 5,
after 12 months. -/
def severanceDays (years : Nat) : Nat := if 1 ≤ years then max (2 * years) 5 else 0

/-- Ontario severance pay, section 65: a week of wages for each year, with the completed months as
twelfths, and at most 26 weeks. -/
def severance (weekWage : Int) (years months : Nat) : Int :=
  min (roundDiv (weekWage * (12 * years + months)) 12) (26 * weekWage)

/-- The notice for a group: the least number of employees, and the weeks. The employer counts the
employees dismissed at one place in the period that the law names: 4 weeks, and 2 months in British
Columbia, Prince Edward Island and Quebec. Alberta's notice is to the Minister only. -/
def group : Place → List (Nat × Nat)
  -- Section 212 of the Code.
  | .CA => [(50, 16)]
  -- Section 137.
  | .AB => [(50, 4)]
  -- Section 64.
  | .BC => [(50, 8), (101, 12), (301, 16)]
  -- Section 67(1).
  | .MB => [(50, 10), (101, 14), (300, 18)]
  -- Section 32(1): "more than ten".
  | .NB => [(11, 6)]
  -- Section 57.
  | .NL | .ON => [(50, 8), (200, 12), (500, 16)]
  -- Nova Scotia, section 72(2). Quebec, sections 84.0.1 and 84.0.4.
  | .NS | .QC => [(10, 8), (100, 12), (300, 16)]
  -- Section 61(1).
  | .PE => [(10, 6)]
  -- Section 2-62 of the Act and 6-2 of the Regulations.
  | .SK => [(25, 4), (50, 8), (100, 12)]
  -- The Northwest Territories, section 41. Nunavut, section 14.07. Yukon, section 58.
  | .NT | .NU | .YT => [(25, 4), (50, 8), (100, 12), (300, 16)]

/-- New Brunswick and Prince Edward Island: the group is also at least 25% of the employees. -/
def quarter : Place → Bool
  | .NB | .PE => true
  | _ => false

def groupWeeks (p : Place) (employees : Nat) : Nat :=
  (((group p).filter (·.1 ≤ employees)).getLast?.map (·.2)).getD 0

/-- The federal page: 49 employees are not a group, 50 are. Manitoba: 100 and 101. -/
example : [groupWeeks .CA 49, groupWeeks .CA 50, groupWeeks .MB 100, groupWeeks .MB 101, groupWeeks .QC 12,
    groupWeeks .QC 140] = [0, 16, 10, 14, 8, 12] := by decide

/-! ## Examples from the governments' pages -/

/-- Ontario: Sarah, 3.5 years. Quebec: hired February 8, laid off May 7. Alberta: 11 years. -/
example : [weeks (employer .ON) ⟨3, 6, 0⟩, weeks (employer .QC) ⟨0, 3, 0⟩, weeks (employer .AB) ⟨11, 0, 0⟩] =
    [some 3, some 1, some 8] := by decide
/-- British Columbia: three years to the day give 2 weeks, 4 and a half years give 4, 6 months give 1. -/
example : [weeks (employer .BC) ⟨3, 0, 0⟩, weeks (employer .BC) ⟨4, 6, 0⟩, weeks (employer .BC) ⟨0, 6, 0⟩] =
    [some 2, some 4, some 1] := by decide
/-- Saskatchewan: a year to the day gives one week. Alberta needs the days in the first year. -/
example : [weeks (employer .SK) ⟨1, 0, 0⟩, weeks (employer .SK) ⟨1, 0, 1⟩, weeks (employer .AB) ⟨0, 3, 0⟩,
    weeks (employer .AB) ⟨0, 3, 0⟩ (some 91)] = [some 1, some 2, none, some 1] := by decide
/-- Ontario: Gerry, $1,800 in 10 weeks, 4 weeks. Saskatchewan: $7,000 in 13 weeks, one week. -/
example : [average [18000, 18000, 18000, 18000, 18000, 18000, 18000, 18000, 18000, 18000] 4,
    average [700000] 1, roundDiv (700000 * 1) 13] = [72000, 700000, 53846] := by decide
/-- Ontario: Susan, $1,000 a week, 7 years and 9 months. -/
example : severance 100000 7 9 = 775000 := by decide

/-! ## Theorems -/

def ordered (steps : List Step) : Bool :=
  (steps.zip steps.tail).all fun (a, b) =>
    a.weeks < b.weeks && b.bound.unit == .months && (a.bound.unit == .days || a.bound.n < b.bound.n ||
      (a.bound.n == b.bound.n && !a.bound.after && b.bound.after))

/-- In every table a longer employment has a longer notice, and no notice is more than 8 weeks. A
table counts days in its first step only, and for less than a year. -/
theorem monotone : places.all (fun (_, p) => [employer p, employee p].all fun t =>
    ordered t && t.all (fun s => 1 ≤ s.weeks && s.weeks ≤ 8 && (s.bound.unit == .months || s.bound.n ≤ 365))) = true := by
  decide

/-- A larger group never has a shorter notice. -/
theorem group_monotone : places.all (fun (_, p) => !(group p).isEmpty &&
    ((group p).zip (group p).tail).all fun (a, b) => a.1 < b.1 && a.2 < b.2) = true := by decide

/-- Every place has a notice for the employer. -/
theorem all_places : places.all (fun (_, p) => !(employer p).isEmpty) = true := by decide

/-- A longer employment never has less federal severance pay, and a year has at least 5 days. -/
theorem severanceDays_monotone (a b : Nat) (h : a ≤ b) : severanceDays a ≤ severanceDays b := by
  simp only [severanceDays]
  split <;> split <;> omega

theorem severanceDays_least (y : Nat) (h : 1 ≤ y) : 5 ≤ severanceDays y := by
  simp only [severanceDays]
  split <;> omega

/-- Ontario severance pay is never more than 26 weeks of wages. -/
theorem severance_cap (w : Int) (y m : Nat) : severance w y m ≤ 26 * w := by
  simp only [severance]
  omega

/-- A longer employment never has less Ontario severance pay. -/
theorem severance_monotone (w : Int) (y m y' m' : Nat) (hw : 0 ≤ w) (h : 12 * y + m ≤ 12 * y' + m') :
    severance w y m ≤ severance w y' m' := by
  have h' : w * ((12 * y + m : Nat) : Int) ≤ w * ((12 * y' + m' : Nat) : Int) :=
    Int.mul_le_mul_of_nonneg_left (by omega) hw
  simp only [severance, roundDiv]
  push_cast at h'
  omega

private theorem fold_none (s : Service) (o : Option Nat) (t : List Step) :
    t.foldl (fun acc st => match acc, met st.bound s o with
      | some w, some reached => some (if reached then st.weeks else w)
      | _, _ => none) none = none := by
  induction t with
  | nil => rfl
  | cons st rest ih => simpa [List.foldl] using ih

private theorem fold_mono (s1 s2 : Service) (o1 o2 : Option Nat) (t : List Step)
    (ht : t.Pairwise (fun a b => a.weeks ≤ b.weeks))
    (hm : ∀ st ∈ t, met st.bound s1 o1 = some true → met st.bound s2 o2 = some true)
    (x1 x2 w1 w2 : Nat) (hx : x1 ≤ x2) (hb : ∀ st ∈ t, x1 ≤ st.weeks)
    (h1 : t.foldl (fun acc st => match acc, met st.bound s1 o1 with
      | some w, some reached => some (if reached then st.weeks else w)
      | _, _ => none) (some x1) = some w1)
    (h2 : t.foldl (fun acc st => match acc, met st.bound s2 o2 with
      | some w, some reached => some (if reached then st.weeks else w)
      | _, _ => none) (some x2) = some w2) : w1 ≤ w2 := by
  induction t generalizing x1 x2 with
  | nil => simp at h1 h2; omega
  | cons st rest ih =>
    simp only [List.foldl] at h1 h2
    have hp := List.pairwise_cons.mp ht
    have hm' : ∀ st' ∈ rest, met st'.bound s1 o1 = some true → met st'.bound s2 o2 = some true :=
      fun st' h => hm st' (List.mem_cons_of_mem _ h)
    cases e1 : met st.bound s1 o1 with
    | none => rw [e1] at h1; simp only [fold_none] at h1; cases h1
    | some b1 =>
    cases e2 : met st.bound s2 o2 with
    | none => rw [e2] at h2; simp only [fold_none] at h2; cases h2
    | some b2 =>
    rw [e1] at h1; rw [e2] at h2
    cases b1 with
    | true =>
      have := hm st (List.mem_cons_self ..) e1
      rw [e2] at this; cases this
      exact ih hp.2 hm' st.weeks st.weeks (Nat.le_refl _) (fun st' h => hp.1 st' h) h1 h2
    | false =>
      have hs := hb st (List.mem_cons_self ..)
      refine ih hp.2 hm' x1 (if b2 then st.weeks else x2) ?_ (fun st' h => hb st' (List.mem_cons_of_mem _ h)) h1 h2
      cases b2 <;> simp <;> omega

/-- The weeks of notice never go down when every step that one service reaches, the other reaches
too, for a table whose weeks never go down. -/
theorem weeks_mono (t : List Step) (ht : t.Pairwise (fun a b => a.weeks ≤ b.weeks))
    (s1 s2 : Service) (o1 o2 : Option Nat)
    (hm : ∀ st ∈ t, met st.bound s1 o1 = some true → met st.bound s2 o2 = some true)
    (w1 w2 : Nat) (h1 : weeks t s1 o1 = some w1) (h2 : weeks t s2 o2 = some w2) : w1 ≤ w2 :=
  fold_mono s1 s2 o1 o2 t ht hm 0 0 w1 w2 (Nat.le_refl _) (fun _ _ => Nat.zero_le _) h1 h2

/-- More service reaches every bound that less service reaches. -/
theorem met_mono (b : Bound) (s1 s2 : Service) (o1 o2 : Option Nat) (hk : s1.key ≤ s2.key)
    (hy : s1.years ≤ s2.years) (hd : ∀ a, o1 = some a → s2.years = 0 → ∃ c, o2 = some c ∧ a ≤ c)
    (h : met b s1 o1 = some true) : met b s2 o2 = some true := by
  unfold met at *
  cases hu : b.unit <;> simp only [hu] at h ⊢
  · by_cases hy2 : 1 ≤ s2.years
    · simp [hy2]
    · have hy1 : ¬ 1 ≤ s1.years := by omega
      simp only [hy1, hy2, ite_false] at h ⊢
      cases ho : o1 with
      | none => rw [ho] at h; cases h
      | some a =>
        rw [ho] at h
        obtain ⟨c, hc, hac⟩ := hd a ho (by omega)
        rw [hc]
        cases hb : b.after <;> simp [hb] at h ⊢ <;> omega
  · cases hb : b.after <;> simp [hb] at h ⊢ <;> omega

/-- The weeks of every table never go down from one step to the next. -/
theorem tables_sorted (p : Place) :
    (employer p).Pairwise (fun a b => a.weeks ≤ b.weeks) ∧ (employee p).Pairwise (fun a b => a.weeks ≤ b.weeks) := by
  cases p <;> decide

/-- A longer employment never has a shorter notice, from the employer or the employee. -/
theorem notice_monotone (p : Place) (s1 s2 : Service) (o1 o2 : Option Nat) (hk : s1.key ≤ s2.key)
    (hy : s1.years ≤ s2.years) (hd : ∀ a, o1 = some a → s2.years = 0 → ∃ c, o2 = some c ∧ a ≤ c)
    (w1 w2 : Nat) :
    (weeks (employer p) s1 o1 = some w1 → weeks (employer p) s2 o2 = some w2 → w1 ≤ w2) ∧
    (weeks (employee p) s1 o1 = some w1 → weeks (employee p) s2 o2 = some w2 → w1 ≤ w2) :=
  ⟨weeks_mono _ (tables_sorted p).1 s1 s2 o1 o2 (fun st _ => met_mono st.bound s1 s2 o1 o2 hk hy hd) w1 w2,
   weeks_mono _ (tables_sorted p).2 s1 s2 o1 o2 (fun st _ => met_mono st.bound s1 s2 o1 o2 hk hy hd) w1 w2⟩

end Employment.Termination
