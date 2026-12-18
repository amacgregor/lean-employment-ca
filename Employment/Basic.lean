/-!
# Units and jurisdictions

Money is in cents and time in minutes, as integers.
-/

namespace Employment

inductive Place where
  | CA | AB | BC | MB | NB | NL | NS | NT | NU | ON | PE | QC | SK | YT
  deriving DecidableEq, Repr

/-- `CA` is the Canada Labour Code, for employers that are federally regulated. -/
def places : List (String × Place) :=
  [("CA", .CA), ("AB", .AB), ("BC", .BC), ("MB", .MB), ("NB", .NB), ("NL", .NL), ("NS", .NS),
   ("NT", .NT), ("NU", .NU), ("ON", .ON), ("PE", .PE), ("QC", .QC), ("SK", .SK), ("YT", .YT)]

/-- `n / d`, rounded half up. -/
def roundDiv (n d : Int) : Int := (2 * n + d) / (2 * d)

/-- Pay for some minutes at an hourly rate, times `num / den`. Rounded once. -/
def pay (rate minutes : Int) (num : Int := 1) (den : Int := 1) : Int :=
  roundDiv (rate * minutes * num) (60 * den)

end Employment
