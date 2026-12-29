# Maintaining the rules

## Files

| Path | Contents |
|---|---|
| `Employment/Basic.lean` | `Place`, the list `places` with each place's two letters, and the rounding: `roundDiv` and `pay` |
| `Employment/MinimumWage.lean` | Each place's minimum wages with their dates (`row`), the special rates (`special`), Nunavut's formula, and the least time paid for reporting to work (`reporting`) |
| `Employment/Overtime.lean` | Each place's standard day and week (`rule`), the minutes at each rate (`split`), and the overtime rate (`rate`) |
| `Employment/Holiday.lean` | How each place works out holiday pay (`method`), who qualifies (`service`, `shifts`), and pay for work on the holiday (`worked`) |
| `Employment/RegularRate.lean` | The hourly rate of a wage by the week, the month or the pay period (`rate`), and the bases that each place accepts (`allowed`) |
| `Employment/Vacation.lean` | Each place's weeks of vacation and share of wages by years of employment (`steps`) |
| `Employment/Termination.lean` | Each place's notice by length of employment, for the employer and the employee (`employer`, `employee`), and severance pay |
| `Employment/PayPeriod.lean` | The gross pay of a pay period: the sum of the weeks, the holidays, the top-up for reporting to work, and the vacation pay |
| `Employment/Roe.lean` | The record of employment: the pay periods of Blocks 15A, 15B and 15C, and the pay period of each kind of payment (`kinds`) |
| `Employment/Claims.lean` | Each claim in the README's "What is proved" section, stated as a theorem. A claim is on the function that the oracle uses, or says what it leaves out |
| `Employment.lean` | Imports the files above |
| `Oracle.lean` | The command-line program. Its `run…` functions read a request, apply the defaults, refuse what the rules can't answer, and write the result. Start here |
| `scripts/export_vectors.py` | Holds the requests, runs them through the oracle, and writes `vectors/` |
| `scripts/test_oracle.py` | Runs every case in `vectors/` again, and the figures that governments publish (`KNOWN`). Runs each part of a pay period alone and adds the results. If `../lean-payroll-ca` is built, gives each gross pay to its oracle |
| `scripts/check_schemas.py` | Checks `vectors/` against `schema/`, and the fields of each request schema against `oracle fields` |
| `schema/` | JSON Schemas for the request and the result of each mode. Change the schema when you change a field: `modeFields` in `Oracle.lean` has the fields |
| `scripts/readiness.py` | Prints the readiness scorecard, checks `docs/readiness.json` (evidence declarations and `counts`), checks that the README's claims cite `Employment/Claims.lean`, and enforces domain gates |
| `scripts/lint_defaults.lean` | Fails on a statement that leaves an argument with a default at its default, unless the statement is in `allowed` with the reason |
| `vectors/<mode>.jsonl` | Requests with their results, for other languages. Generated |
| `vectors/rules.json` | What `oracle rules` prints. Generated |
| `vectors/errors.jsonl` | Requests that must be refused. Written by hand |
| `docs/sources.md` | Where each rule and rate is from, and where the sources disagree |
| `docs/readiness.json` | Machine-checked readiness scorecard for each domain and dimension |
| `.github/workflows/ci.yml` | The checks that run on every push to `main` and every pull request |

## Add a minimum wage

1. In `MinimumWage.row`, add `(yyyymmdd, some cents)` to the place's list, in date order. The date is the rate's first
   day. `(yyyymmdd, none)` starts a period with no rate on file.
2. Set the row's last number to the last day on which the last rate is known to apply. Later dates are refused.
3. In `scripts/export_vectors.py`, add the day before the change and the day of the change to `dates`, if they aren't
   there.
4. Add a line to `KNOWN` in `scripts/test_oracle.py` for the new rate. If a date is now refused or no longer refused,
   change `vectors/errors.jsonl` to match.
5. Change the "Minimum wages" section of `docs/sources.md`: the source, if it isn't the law or a government page, and
   the list of periods that are refused. Change the table in `README.md` if the period on file has changed.
6. Run the [checks](../CONTRIBUTING.md#before-you-open-a-pull-request).

The build fails if a place's dates are out of order or a rate is lower than the one before
(`MinimumWage.increasing`).

## Add a rule

| Rule | Where |
|---|---|
| The standard day and week, double time, overtime on the minimum wage, a holiday in the week | `Overtime.rule` |
| The method for holiday pay | `Holiday.method`, with `Holiday.share` and `Holiday.average` |
| Commissions in holiday pay | `Holiday.commissions` |
| Who qualifies for holiday pay | `Holiday.service` and `Holiday.shifts` |
| Pay for work on a holiday | `Holiday.worked`, and `runHoliday` in `Oracle.lean` for an employee who doesn't qualify |
| Weeks of vacation and the share of wages | `Vacation.steps` |
| The notice at the end of an employment | `Termination.employer` and `Termination.employee` |
| Reporting pay | `MinimumWage.reporting`, and `runReporting` in `Oracle.lean` for New Brunswick's exemption |
| A special minimum wage | `MinimumWage.special` |
| A job with its own overtime limits | `Overtime.groups` |

1. Change the definition. Use `none`, or an empty list in `Vacation.steps`, for a rule that nobody has read, so that
   the oracle refuses the request.
2. If the source prints a worked figure, add it as an `example` in the same file, and to `KNOWN` in
   `scripts/test_oracle.py`.
3. For a new request field, read it in the mode's `run…` function in `Oracle.lean` and add its name to that function's
   call of `check`. `check` refuses every field that isn't named there. Describe the field in the comment at the top
   of `Oracle.lean`.
4. If a library needs the new value as data, add it to `rulesJson` in `Oracle.lean`.
5. Add requests that use the rule to `scripts/export_vectors.py`, and each new refusal to `vectors/errors.jsonl`.
6. Add the source to `docs/sources.md`, with any point where the law and its guide disagree.
7. Raise `specVersion`, then run the checks.

## Add a jurisdiction

1. Add the name to `Place` and to `places` in `Employment/Basic.lean`.
2. Run `lake build`. It fails at each function that has no case for the new place: `MinimumWage.row`,
   `MinimumWage.reporting`, `Overtime.rule`, `Holiday.method`, `Holiday.service`, `Holiday.shifts` and
   `Vacation.steps`. Add the cases.
3. Read `Holiday.commissions` and `Holiday.worked` too. Each has a default case, so the build doesn't stop there.
4. Add the two letters to `PLACES` in `scripts/export_vectors.py`.
5. Add the place to the table in `README.md` and to the table at the top of `docs/sources.md`.
6. Raise the second number of `specVersion`, then run the checks.

The theorems `MinimumWage.increasing`, `Overtime.rules_sound`, `Vacation.step_monotone` and `Vacation.pay_week_share`
cover every place, so the build checks the new one.

## The readiness record

`docs/readiness.json` lists the work for each domain. Each item has an `id`, a `scope`, a `dimension`, a `weight`, a
`title` and a `status`:

| Status | Meaning | Needs |
|---|---|---|
| `done` | The work is in the repository | `evidence` |
| `n/a` | The law gives no rule, so there is nothing to do | `note` |
| `open` | Not done. It blocks the domain's gate | `note` |
| `deferred` | Put off. It lowers the score but doesn't block the gate. The maintainer approves each one | `note` |
| `out-of-scope` | Left out of the score. The maintainer approves each one | `note` |

Each line of `evidence` is `path` or `path:text`. `scripts/readiness.py --check` fails if a line doesn't hold:

* In a `.lean` file, a name such as `Employment/Overtime.lean:rule` must be a declaration in that file. Other text,
  such as the start of an `example` or a field name in quotes, must be in the file outside the comments.
* An item of the `proofs` dimension must name a `theorem` or a `lemma`. A `done` one must also cite a theorem in
  `Employment/Claims.lean`.
* Each claim in the README's "What is proved" section must cite a theorem in `Employment/Claims.lean`.
* In any other file, the text must be in the file.

An item can also have `counts`: a list of `{"file", "path" or "paths", "equals"}`. The check reads the JSON file,
follows each path of keys and positions to an integer, adds them, and fails if the sum isn't `equals`.

A domain's score is the mean of its dimensions' scores, and a dimension's score is the weight that is `done` or
`n/a` out of the weight that isn't `out-of-scope`. The total is the mean of the domains.
`python3 scripts/readiness.py --gate` fails while the domain in `activeDomain` has an `open` item.

## Versions

`specVersion` in `Oracle.lean` covers the test cases, `rules.json` and the fields. Raise:

* the first number, when a library must change its code, or when the same request gives a different result
* the second, for a new jurisdiction, field or kind of case, or a minimum wage for dates that were refused
* the third, for anything else

Before version 1.0.0, a change that gives a different result for the same request raises the second number.

Change the version in `README.md` too. Run the exporter, which copies the version into `vectors/rules.json`. Commit,
and tag the commit with the same version, such as `v0.8.0`.

## What CI checks

* No file in `Employment/`, and not `Oracle.lean`, has the word `sorry` or `native_decide`.
* `lake build Employment oracle` passes. That checks every theorem and every `example`.
* `scripts/lint_defaults.lean` passes: no statement leaves an argument at its default without a reason.
* `scripts/export_vectors.py` changes no file.
* `scripts/test_oracle.py` passes.
* `scripts/check_schemas.py` passes: each line in `vectors/` matches its schema, and each request schema has the fields
  that the oracle takes.
* `scripts/readiness.py --check` passes.
