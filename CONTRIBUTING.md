# Contributing

The laws decide every rule. A government's guide explains a law. Where they disagree, the rule follows the law, and
[docs/sources.md](docs/sources.md) records the difference.

To change a rule or a rate, quote the section of the law or the government page that states it, and add the source to
`docs/sources.md`. Never guess. If nobody has read the source, the oracle must refuse the request.

## Reporting a wrong amount

Open an issue with the mode, the request as JSON, the result you got, the result you expected, and its source. Don't
post a real person's pay. Change the amounts first.

## Before you open a pull request

```sh
lake build
lake env lean scripts/lint_defaults.lean
python3 scripts/export_vectors.py
python3 scripts/test_oracle.py
uv run --no-project --with jsonschema python scripts/check_schemas.py
python3 scripts/readiness.py --check
```

Commit the files that `export_vectors.py` writes in `vectors/`. CI fails if one is out of date, or if a Lean file has
the word `sorry` or `native_decide`.

A claim in the README's "What is proved" section cites a theorem in `Employment/Claims.lean`, and so does each done
proofs item in `docs/readiness.json`. `readiness.py --check` fails if one doesn't. State the claim in `Claims.lean`
on the function that the oracle uses, so a theorem that proves less stops the build.

A theorem that leaves out an argument with a default covers only the default. `lint_defaults.lean` fails on each
statement that does that. If the statement means to use the default, add it to `allowed` with the reason.

`export_vectors.py` leaves `vectors/errors.jsonl` alone. Add a line there by hand for each new kind of refusal.

For a figure that a government publishes, add an `example` to the Lean file and a line to `KNOWN` in
`scripts/test_oracle.py`.
