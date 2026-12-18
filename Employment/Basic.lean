/-!
# Units and jurisdictions

Money is in cents and time in minutes, as integers. Ontario, Prince Edward Island, Yukon and the
Northwest Territories are not here yet: we haven't read their rules.
-/

namespace Employment

inductive Place where
  | CA | AB | BC | MB | NB | NL | NS | NU | QC | SK
  deriving DecidableEq, Repr

/-- `CA` is the Canada Labour Code, for employers that are federally regulated. -/
def places : List (String × Place) :=
  [("CA", .CA), ("AB", .AB), ("BC", .BC), ("MB", .MB), ("NB", .NB), ("NL", .NL), ("NS", .NS),
   ("NU", .NU), ("QC", .QC), ("SK", .SK)]

/-- `n / d`, rounded half up. -/
def roundDiv (n d : Int) : Int := (2 * n + d) / (2 * d)

/-- Pay for some minutes at an hourly rate, times `num / den`. Rounded once. -/
def pay (rate minutes : Int) (num : Int := 1) (den : Int := 1) : Int :=
  roundDiv (rate * minutes * num) (60 * den)

end Employment
