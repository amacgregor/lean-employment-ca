import Employment.Basic

/-!
# The hourly rate of an employee who isn't paid by the hour

Overtime is 1.5 times the regular rate. For a wage by the week or the month, the law or the guide of
some places says how to find that rate. `minutes` is the regular working time in a week, or the time
worked in the pay period for `period`.

* British Columbia, section 1: the weekly wage divided by the hours, the monthly wage times 12 divided
  by 52 times the hours, the yearly wage divided by 52 times the hours, and for piece work or
  commission the wages of the pay period divided by its hours.
* Manitoba, section 1: the same for a week and a month, and times 24 for a wage paid twice a month.
* Saskatchewan and Yukon: the same for a week and a month. Saskatchewan counts at most 40 hours.
* Ontario and Quebec: the weekly wage divided by the hours of the regular week. In Ontario a fixed
  salary for hours that vary is divided by 44.

* Federal, section 20 of the Regulations: for pay by a basis of time that isn't the hour, the wages
  for the work divided by the hours of the work. That is `period`.
* The Northwest Territories, section 9(3) and (4), and Alberta's page on overtime: for pay that isn't
  by time, the minimum wage, and for pay partly by time, the greater of the hourly rate of that part
  and the minimum wage. That is `incentive`, and `rate` doesn't apply to it.

New Brunswick and Newfoundland and Labrador pay overtime on the minimum wage, so they need no rule.
The laws of Nova Scotia, Prince Edward Island and Nunavut give no rule, so those are refused, as are
the other bases.
-/

namespace Employment.RegularRate

inductive Basis where
  | weekly | biweekly | semimonthly | monthly | yearly | period | incentive
  deriving DecidableEq, Repr

def bases : List (String × Basis) :=
  [("weekly", .weekly), ("biweekly", .biweekly), ("semimonthly", .semimonthly), ("monthly", .monthly),
   ("yearly", .yearly), ("period", .period), ("incentive", .incentive)]

def allowed : Place → List Basis
  | .BC => [.weekly, .monthly, .yearly, .period]
  | .MB => [.weekly, .biweekly, .semimonthly, .monthly]
  | .SK => [.weekly, .monthly, .period]
  | .YT => [.weekly, .monthly]
  | .ON | .QC => [.weekly]
  | .CA => [.period]
  | .AB | .NT => [.incentive]
  | _ => []

/-- The rate in cents for an hour. `minutes` must be more than 0. -/
def rate (b : Basis) (amount minutes : Int) : Int :=
  match b with
  | .weekly | .period | .incentive => roundDiv (amount * 60) minutes
  | .biweekly => roundDiv (amount * 60) (2 * minutes)
  | .semimonthly => roundDiv (amount * 24 * 60) (52 * minutes)
  | .monthly => roundDiv (amount * 12 * 60) (52 * minutes)
  | .yearly => roundDiv (amount * 60) (52 * minutes)

/-- Ontario: $950 for 44 hours and $750 for 40. Yukon: $1,000 a week and $2,500 a month for 40 hours.
Saskatchewan: $2,500 a month for 37.5 hours. Manitoba: $800 for 40. Quebec: $1,120 for 40. -/
example : [rate .weekly 95000 2640, rate .weekly 75000 2400, rate .weekly 100000 2400, rate .monthly 250000 2400,
    rate .monthly 250000 2250, rate .weekly 80000 2400, rate .weekly 112000 2400] =
    [2159, 1875, 2500, 1442, 1538, 2000, 2800] := by decide

end Employment.RegularRate
