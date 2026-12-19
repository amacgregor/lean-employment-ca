# Writing a library in another language

Port the rules, then run the cases in `vectors/`. A library passes when it gives the same result for every case, and
refuses every request in `errors.jsonl`.

## What to port

| Mode | Function in `Oracle.lean` | Rules |
|---|---|---|
| `minimum-wage` | `runMinimum` | `Employment/MinimumWage.lean` |
| `overtime` | `runOvertime` | `Employment/Overtime.lean` |
| `holiday` | `runHoliday` | `Employment/Holiday.lean` |
| `vacation` | `runVacation` | `Employment/Vacation.lean` |
| `reporting` | `runReporting` | `reporting` in `Employment/MinimumWage.lean` |
| `averaging` | `runAveraging` | `averaging` and `averaged` in `Employment/Overtime.lean` |
| `regular-rate` | `runRegularRate` | `Employment/RegularRate.lean` |
| `termination` | `runTermination` | `Employment/Termination.lean` |
| `group-termination` | `runGroup` | `group` in `Employment/Termination.lean` |
| `severance` | `runSeverance` | `severanceDays` and `severance` in `Employment/Termination.lean` |
| `roe` | `runRoe` | `Employment/Roe.lean` |
| `pay-period` | `runPeriod` | `Employment/PayPeriod.lean`, and the `run…` function of each part |

Port the `run…` function as well as the rules. It has the defaults and the refusals, and for holidays and reporting pay
it has part of the calculation. The comment at the top of [`Oracle.lean`](../Oracle.lean) explains the request fields.

The defaults are:

| Mode | Field | When it is left out |
|---|---|---|
| `overtime` | `holidays` | 0 |
| `overtime` | `holidayMinutes` | 480 for each holiday |
| `holiday` | `commission`, `absent` | `false` |
| `holiday` | `regularDay` | `true` |
| `holiday` | `service` | The employee has enough |
| `holiday`, `reporting` | `minutes` | 0 |
| `reporting` | `scheduled` | 180 |

Where a request can have `date` or `minimumWage`, `minimumWage` wins if it has both.

An `overtime` result has `"underMinimum": true` when the minimum wage is known and `rate` is below it. Otherwise the
field is absent.

## The rules as data

[`schema/`](../schema) has a JSON Schema for the request and the result of each mode, with the unit of every field.

`vectors/rules.json` is what `oracle rules` prints. `roe` has the numbers of pay periods for the `hours` and the
`earnings` of each pay period type, and each kind of payment: whether it is `insurable`, whether its `hours` count, and
its `period` (`last`, `paid` or `either`). Under `places`, each place has:

| Field | Contents |
|---|---|
| `minimumWage.rates` | Pairs of a first day and a rate. A rate of `null` starts a period with no rate on file |
| `minimumWage.last` | The last day on which the last rate is known to apply. Refuse later dates |
| `minimumWage.special` | For each `kind` of special rate, its `unit`, `rates` and `last` |
| `overtime.day`, `overtime.week` | The standard day and week. `day` is `null` where only the week counts |
| `overtime.double` | Minutes in a day after which the rate is double, or `null` |
| `overtime.onMinimumWage` | `true` where overtime is 1.5 times the minimum wage |
| `overtime.holiday` | How much shorter the standard week is for each holiday in it. `null` means refuse `holidays` |
| `holiday.method` | `share`, `average`, `normalOrShare` or `normalOrAverage`, after `Employment.Holiday.Method.` |
| `holiday.commissions` | `true` where commissions have their own rule |
| `holiday.service` | The least service to qualify and what is counted, or `null` |
| `holiday.shifts` | `true` where an absence on the working day before or after loses the holiday |
| `vacation` | Steps, each with the `years` completed, the `weeks` and the `share`. Empty means refuse |
| `vacationBase` | For `pay-period` without `wages`: whether `overtime`, `holiday`, `holidayWork` and `reporting` pay are in the wages of the vacation pay. `null` for a part or for the place means refuse |
| `termination` | `employer` and `employee`: steps, each with a length of employment (`n` `unit`s; `after` means more than), and the `weeks` of notice. `employee` is empty where the law asks for none |
| `groupTermination` | `steps`: the least `employees` and the `weeks`. `quarter`: the group is also 25% of the employees |
| `reporting.minutes` | The least time paid, for a shift of 180 minutes. `reporting` is `null` where there is no rule |
| `reporting.onMinimumWage` | `true` where that time is paid at the minimum wage |
| `overtime.groups` | For each job with its own limits, the `day`, the `week`, the `days` that the limit covers, and the `holiday` minutes |
| `overtime.dayOff` | The rate for work on a day off in a week with a holiday, as halves: 4 is double. Or `null` |
| `overtime.averaging` | The `least` and `most` weeks of an averaging agreement and its `counting`, or `null` |
| `regularRate` | The bases that `regular-rate` accepts |

These rules are only in the Lean files:

* The rates of 1.5 times and double.
* The parts of the wages that are holiday pay: a twentieth, a sixtieth for commissions, and a tenth in Yukon.
* Pay for work on a holiday, with British Columbia's double time after 12 hours and Newfoundland and Labrador's rule.
* Reporting pay in Newfoundland and Labrador: the time worked at the employee's rate, and the rest of the three
  hours at the minimum wage.
* Work on a holiday by an employee who doesn't qualify, which has a rule only in British Columbia and Ontario.
* Reporting pay for other shifts. British Columbia pays 240 minutes when the shift is over 480. Manitoba and Ontario
  pay the shift if it is under 180.
* New Brunswick's reporting pay, which isn't for an employee paid twice the minimum wage or more.

## Units

| Value | Unit |
|---|---|
| Money | Cents. `rate` and `minimumWage` are cents for an hour |
| Time | Minutes |
| `date` in a request | A string, `"2026-12-18"` |
| A date in `rules.json` | A number, `20261218` |
| `years` | Whole years of employment completed |
| `share` | Two numbers. The share is the first divided by the second |

Every number is a whole number, zero or more. Refuse a negative number, and one with a fraction such as `20.5`.

A date that isn't in the calendar, such as `2026-02-29`, is refused.

## Rounding

Use integers, never floating point. Round half up:

```text
roundDiv(n, d) = floor((2 × n + d) / (2 × d))
pay(rate, minutes, num, den) = roundDiv(rate × minutes × num, 60 × den)
```

No amount is negative, so integer division that rounds toward zero gives the same result.

Round each amount once, from exact numbers. The amounts are:

| Amount | Formula |
|---|---|
| `overtimeRate` | `roundDiv(3 × rate, 2)`. On the minimum wage, `rate` or `roundDiv(3 × minimumWage, 2)`, whichever is more |
| Overtime `pay` | `pay(rate, regular, 1, 1) + pay(overtimeRate, half, 1, 1) + pay(rate, double, 2, 1)` |
| `holidayPay`, as a share | `roundDiv(wages, 20)`, or 60 for commissions, or 10 in Yukon |
| `holidayPay`, as an average | `roundDiv(wages, days)` |
| `workedPay` | `pay(rate, minutes, 3, 2)` |
| Vacation `pay` | `roundDiv(wages × share[0], share[1])` |
| Reporting `pay` | `pay(rate, minutes, 1, 1)` or the pay for the least time, whichever is more |

Overtime pay uses the rounded `overtimeRate`. At $17.75 an hour the rate is 2663, so 360 minutes pay 15978 and not
15975.

`workedPay` doesn't use it. At $19.99 an hour, 781 minutes on a holiday in Ontario pay 39030. With a rounded rate of
2999 they would pay 39037.

In British Columbia, `workedPay` is two amounts, each rounded: the first 720 minutes at 1.5 times and the rest at
double.

## Test cases

`vectors/<mode>.jsonl` has one case on each line, with the `request` and the `result`:

```json
{"request": {"place": "SK", "wages": 2800000, "years": 10}, "result": {"pay": 215385, "share": [4, 52], "weeks": 4}}
```

| File in `vectors/` | Cases |
|---|---|
| `minimum-wage.jsonl` | Every place, on the days around each change of rate |
| `overtime.jsonl` | Weeks of 1 to 7 days at three rates, weeks with a holiday, and the jobs with their own limits |
| `averaging.jsonl` | Agreements by the week, and agreements with a schedule for each day |
| `regular-rate.jsonl` | Wages by each basis, in the places that have a rule |
| `holiday.jsonl` | Holidays worked and not worked, with and without the conditions to qualify |
| `vacation.jsonl` | 0 to 16 years of employment |
| `termination.jsonl` | 25 lengths of employment on each side of the steps, with and without wages |
| `group-termination.jsonl` | Groups of 0 to 2,000 employees |
| `severance.jsonl` | Federal and Ontario severance pay for the same lengths |
| `roe.jsonl` | Records of 1 to 60 pay periods of each type, on paper and electronic, with and without payments |
| `pay-period.jsonl` | Pay periods of one and two weeks, with and without holidays, reporting pay and vacation pay |
| `reporting.jsonl` | Three rates, five lengths of work and three lengths of shift |
| `errors.jsonl` | Requests to refuse, each with its `mode` and the oracle's `error` |
| `rules.json` | The rules as data |

A request that the oracle refuses isn't in those files.

For more cases, run the oracle. It reads one JSON object on each line:

```sh
echo '{"place":"BC","minutes":[480,600,360,780],"rate":2000}' | .lake/build/bin/oracle overtime
```

## Errors

The oracle answers a refused request with `{"error": "..."}`. Your error messages can differ. Skip a line of
`errors.jsonl` if your types already rule it out, such as `"rate": 20.5`.

Refuse a request when:

* It isn't a JSON object, or it has a field that the mode doesn't know.
* A field is missing, or has the wrong type, a negative number or a fraction.
* `date` isn't like `2026-12-18`.
* `minutes` in an `overtime` request has no days or more than 7, or a day isn't from 0 to 1440.
* `days` is 0 and holiday pay is the wages divided by the days.
* A field isn't for the place: `holidayMinutes` outside Quebec and Manitoba or with no holiday, `regularDay` outside Alberta,
  `service` where it isn't counted, `normal` where holiday pay is always a share or an average, `commission` where
  commissions have no rule.
* The place has no rule on file. That is a holiday in the week where `overtime.holiday` is `null`.
* The date has no minimum wage on file. Never use the rate of another date.
* The rule needs the minimum wage and the request has neither `date` nor `minimumWage`: overtime in New Brunswick and
  Newfoundland and Labrador, and reporting pay in Alberta, New Brunswick, Newfoundland and Labrador, and
  Nova Scotia.

## Versions

Pin your library to one `specVersion` and say which in its README. `rules.json` has it. The first number changes when
your code has to change or the same request gives a different result, the second for a new jurisdiction, field or kind
of case, and the third for anything else.
