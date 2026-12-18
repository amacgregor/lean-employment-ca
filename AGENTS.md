# Instructions for coding agents

This repository has Canadian employment standards in Lean 4, and the test cases for libraries in other languages. Read
[CONTRIBUTING.md](CONTRIBUTING.md) for the checks to run before you commit, and [docs/maintaining.md](docs/maintaining.md)
for the files and how to add a rate, a rule or a jurisdiction. To write a library, start with
[docs/writing-a-library.md](docs/writing-a-library.md).

## Rules

* The laws decide every rule. A guide explains a law. Where they disagree, follow the law and add the
  difference to `docs/sources.md`.
* Never guess a rate or a rule. If a source wasn't read, refuse the request with an error.
* Never use `sorry` or `native_decide`.
* Use integers. Money is in cents and time is in minutes.

## Readiness gate

[`docs/readiness.json`](docs/readiness.json) is the source of truth for section completion.

* Before proposing or starting a new domain (e.g. termination, pay-period, ROE), run `python3 scripts/readiness.py` and `python3 scripts/readiness.py --gate`.
* Do **not** move to a new domain while `activeDomain` has `open` items, unless the user explicitly approves marking each remaining item `deferred` or `out-of-scope` in `docs/readiness.json`.
* Update `docs/readiness.json` whenever you close a gap or discover a new one, and include the readiness score and remaining `open` count in every release or handoff summary.

## Generated files

Change the source and run the script:

| Files | Source | Script |
|---|---|---|
| `vectors/*.jsonl`, except `errors.jsonl` | The oracle, and the requests in the script | `scripts/export_vectors.py` |
| `vectors/rules.json` | `oracle rules` | `scripts/export_vectors.py` |
