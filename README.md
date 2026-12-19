# Canadian employment standards in Lean 4

[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)
[![CI](https://github.com/amacgregor/lean-employment-ca/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/amacgregor/lean-employment-ca/actions/workflows/ci.yml)

Calculates the minimum wage, overtime, holiday pay, vacation pay, pay for reporting to work, and the notice
and severance pay at the end of an employment. The rules are
written in [Lean 4](https://lean-lang.org/), which also proves properties of them, such as that every minute
worked is paid once.

The rules give gross pay. [lean-payroll-ca](https://github.com/amacgregor/lean-payroll-ca) takes gross pay and
gives the deductions.

[`vectors/`](vectors) has the test cases for libraries in other languages, and [`schema/`](schema) defines the fields.

## Coverage

Version 0.8.1 has the Canada Labour Code, every province, and every territory:

| | Minimum wage | Overtime | Holiday pay | Vacation | Reporting pay |
|---|---|---|---|---|---|
| Canada Labour Code (`CA`) | From 2024 | Yes | Yes | Yes | Yes |
| Alberta | From 2024 | Yes | Yes | Yes | Yes |
| British Columbia | From 2024 | Yes | Yes | Yes | Yes |
| Manitoba | From 2024 | Yes | Yes | Yes | Yes |
| New Brunswick | From 2024 | Yes | Yes | Yes | Yes |
| Newfoundland and Labrador | From 2024 | Yes | Yes | Yes | Yes |
| Nova Scotia | From 2024 | Yes | Yes | Yes | Yes |
| Northwest Territories | From 2024 | Yes | Yes | Yes | Yes |
| Nunavut | From 2024 | Yes | Yes | Yes | Yes |
| Ontario | From 2024 | Yes | Yes | Yes | Yes |
| Prince Edward Island | From 2024 | Yes | Yes | Yes | Yes |
| Quebec | From 2024 | Yes | Yes | Yes | Yes |
| Saskatchewan | From 2024 | Yes | Yes | Yes | Yes |
| Yukon | From 2024 | Yes | Yes | Yes | Yes |

A request that the rules can't answer gets an error, never a guess: a date with no minimum wage on file, for
example.

## Quick start

Install [elan](https://github.com/leanprover/elan), then run this from the project folder:

```sh
lake build
echo '{"place":"QC","minutes":[540,540,600,600],"rate":1775,"holidays":1}' | .lake/build/bin/oracle overtime
```

That is a week in Quebec with one holiday and days of 9, 9, 10 and 10 hours, at $17.75 an hour. The result is:

| Field | Value | Meaning |
|---|---:|---|
| `regular` | 1920 | Minutes at the employee's rate |
| `half` | 360 | Minutes at 1.5 times |
| `double` | 0 | Minutes at double |
| `overtimeRate` | 2663 | The rate for an hour at 1.5 times, in cents |
| `pay` | 72778 | Pay for the week, in cents |

Money is in cents and time is in minutes. The oracle reads one request on each line. The comment at the top of
[`Oracle.lean`](Oracle.lean) has every field.

| Command | Request | Result |
|---|---|---|
| `oracle minimum-wage` | `{"place":"ON","date":"2026-12-18"}` | `{"rate":1795}` |
| `oracle holiday` | `{"place":"AB","wages":400000,"days":20,"rate":2500,"minutes":480}` | `{"eligible":true,"holidayPay":20000,"total":50000,"workedPay":30000}` |
| `oracle vacation` | `{"place":"SK","years":10,"wages":2800000}` | `{"pay":215385,"share":[4,52],"weeks":4}` |
| `oracle reporting` | `{"place":"NS","rate":2000,"minutes":60,"minimumWage":1675}` | `{"paidMinutes":60,"pay":5025}` |
| `oracle regular-rate` | `{"place":"ON","basis":"weekly","amount":95000,"minutes":2640}` | `{"rate":2159}` |
| `oracle averaging` | `{"place":"NS","minutes":[3600,3600,2400,2400],"rate":2000}` | `{"double":0,"half":480,"overtimeRate":3000,"pay":408000,"regular":11520}` |
| `oracle termination` | `{"place":"ON","years":3,"months":6,"weekWage":80000}` | `{"employeeWeeks":null,"pay":240000,"payWeeks":3,"weeks":3}` |
| `oracle severance` | `{"place":"CA","years":6,"months":3,"dayWage":20000}` | `{"days":12,"pay":240000}` |
| `oracle group-termination` | `{"place":"MB","employees":101}` | `{"weeks":14}` |
| `oracle roe` | `{"payPeriod":"weekly","periods":[{"minutes":2400,"earnings":128636}],"payments":[{"kind":"vacationOnSeparation","amount":245000}]}` | `{"hours":40,"earnings":373636,"periods":[373636]}` |
| `oracle pay-period` | `{"place":"ON","weeks":[{"minutes":[480,480,480,480,480,480],"rate":2000}],"holidays":[{"wages":320000}]}` | `{"wages":100000,"holidayPay":16000,"gross":116000,…}` |

`oracle rules` takes no request. It prints each place's minimum wages, overtime limits, vacation steps, and
conditions for holiday pay and reporting pay, as JSON.

## What is proved

* The two ways that governments describe daily and weekly overtime give the same minutes
  (`Overtime.methods_agree`). One is "the greater of the daily and weekly totals". The other is "daily overtime,
  then weekly overtime on the first 8 hours of each day".
* Every minute worked is paid once, as regular time, at 1.5 times or at double (`Overtime.split_total`).
* An employee whose rate is at least the minimum wage is paid at least the minimum wage for regular time, and
  time at 1.5 times or at double never pays less than regular time would (`Overtime.wage_floor`).
* Holiday pay is never more than a day's wages. That holds for a twentieth of four weeks' wages
  (`Holiday.share_le`) and for the average day (`Holiday.average_le`).
* Minimum wages are in date order and never go down (`MinimumWage.increasing`).
* More years of employment never give fewer weeks of vacation or a smaller share of wages (`Vacation.monotone`),
  and each week of vacation is paid at least 1/52 of the year's wages (`Vacation.week_share`).
* A longer employment never has a shorter notice, and no notice is more than 8 weeks (`Termination.monotone`).
  Ontario's severance pay is never more than 26 weeks of wages (`Termination.severance_cap`).
* On a record of employment, each payment is counted once in one pay period (`Roe.allocate_sum`), and Block 15B is the sum
  of the first pay periods of Block 15C (`Roe.blockB_of_blockC`).
* A pay period that is cut in two has the same gross pay (`PayPeriod.gross_add`). A day with pay for reporting to work
  is paid once (`PayPeriod.topUp_once`). At a rate that isn't under the minimum wage, a week pays at least the minimum
  wage for all its time, less a cent of rounding at most (`PayPeriod.week_floor`).
* Work on a holiday in Newfoundland and Labrador is paid at least twice the wages for the hours
  (`Holiday.newfoundland`).

The examples on the governments' pages are `example`s in the Lean files, so the build fails if a rule stops
giving the published figure.

## Checks

```sh
lake build
python3 scripts/export_vectors.py   # rewrites vectors/
python3 scripts/test_oracle.py
```

[`vectors/`](vectors) has 7,250 requests with their results, and `errors.jsonl` has 127 requests that must be
refused. A library in another language passes when it gives the same answers.

## Limits

[docs/sources.md](docs/sources.md) has the source of each rule, the rates we couldn't confirm, and the points
where a law and its guide disagree.

`minimum-wage` takes `kind` for the special minimum wages of Alberta, British Columbia, New Brunswick, Nova Scotia,
Ontario and Quebec, such as `student` and `tips`. `oracle rules` lists them.

For the end of an employment, the rules give the length of the notice and the pay. They don't decide who has
no notice, such as an employee dismissed for cause, and they don't say when a layoff becomes a termination.

By the maintainer's decision, the rules leave out time off in place of overtime pay, a day off in place of
holiday pay, and the question of which jobs a law exempts.

Overtime has these gaps. [docs/readiness.json](docs/readiness.json) lists them, and
`python3 scripts/readiness.py` prints the list.

* A week with a holiday in Nova Scotia, Newfoundland and Labrador, and Prince Edward Island, and a holiday not
  worked in British Columbia. Those laws give no rule.
* Averaging by an order or a permit in the territories. The laws leave the terms to the order.
* The jobs with their own limits that `oracle rules` doesn't list, and the jobs with no overtime.
* The hourly rate of an employee who isn't paid by the hour, in Nova Scotia, Prince Edward Island and Nunavut.
  Those laws give no rule.

Notice of termination and severance pay will come later.

The rules are for calculation. They don't say which law applies to an employer, or whether a person is an
employee.

## Documentation

* [Writing a library in another language](docs/writing-a-library.md)
* [Maintaining the rules](docs/maintaining.md)
* [Sources](docs/sources.md)
* [Contributing](CONTRIBUTING.md)

## Licence

[MIT](LICENSE).

This is not an official product of any government, and it is not legal advice.
