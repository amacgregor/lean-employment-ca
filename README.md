# lean-employment-ca

Canadian employment standards in Lean 4. It has the minimum wage, overtime, holiday pay, vacation pay and pay
for reporting to work. The rules give gross pay. [lean-payroll-ca](https://github.com/amacgregor/lean-payroll-ca)
takes gross pay and gives the deductions.

Version 0.2.0 has the Canada Labour Code, every province, and every territory:

| | Minimum wage | Overtime | Holiday pay | Vacation | Reporting pay |
|---|---|---|---|---|---|
| Canada Labour Code (`CA`) | From April 2025 | Yes | Yes | Yes | Yes |
| Alberta | From 2024 | Yes | Yes | Yes | No rule found |
| British Columbia | From 2024 | Yes | Yes | Yes | Yes |
| Manitoba | From 2024 | Yes | Yes | Yes | Yes |
| New Brunswick | From April 2026 | Yes | Yes | Yes | Yes |
| Newfoundland and Labrador | To March 2024, and from April 2026 | Yes | Yes | Yes | No rule found |
| Nova Scotia | From October 2025 | Yes | Yes | Yes | Yes |
| Northwest Territories | From September 2025 | Yes | Yes | Yes | Yes |
| Nunavut | From 2024 to August 2026 | Yes | Yes | Yes | Yes |
| Ontario | From 2024 | Yes | Yes | Yes | Yes |
| Prince Edward Island | From 2024 | Yes | Yes | Yes | Yes |
| Quebec | From May 2025 | Yes | Yes | Yes | Yes |
| Saskatchewan | From October 2025 | Yes | Yes | Yes | Yes |
| Yukon | From April 2025 | Yes | Yes | Not read | Yes |

## Use

```sh
lake build
echo '{"place":"QC","minutes":[540,540,600,600],"rate":1775,"holidays":1}' | .lake/build/bin/oracle overtime
# {"double":0,"half":360,"overtimeRate":2663,"pay":72778,"regular":1920}
```

Money is in cents and time is in minutes. [`Oracle.lean`](Oracle.lean) lists the fields of each request. A request
that the rules can't answer gets an error, never a guess: a date with no minimum wage on file, for example.

`oracle rules` prints every rate, limit and bracket as JSON, for a library that wants the data and not the
program.

## What is proved

* The two ways that governments describe daily and weekly overtime give the same minutes
  (`Overtime.methods_agree`). One is "the greater of the daily and weekly totals". The other is "daily overtime,
  then weekly overtime on the first 8 hours of each day".
* Every minute worked is paid once, as regular time, at 1.5 times or at double (`Overtime.split_total`).
* Minimum wages are in date order and never go down (`MinimumWage.increasing`).
* More years of employment never give fewer weeks of vacation or a smaller share of wages (`Vacation.monotone`),
  and each week of vacation is paid at least 1/52 of the year's wages (`Vacation.week_share`).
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

[`vectors/`](vectors) has 3,053 requests with their results, and `errors.jsonl` has 43 requests that must be
refused. A library in another language passes when it gives the same answers.

## Limits

[docs/sources.md](docs/sources.md) has the source of each rule, the rates we couldn't confirm, and the points
where a law and its guide disagree.

The rules don't cover special minimum wages (students, tips, piece rates, live-in workers), averaging
agreements, banked overtime, a day off in place of holiday pay, construction, trucking, or the jobs that a law
exempts. Notice of
termination and severance pay will come later.

The rules are for calculation. They don't say which law applies to an employer, or whether a person is an
employee.
