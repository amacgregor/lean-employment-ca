# Instructions for coding agents

Canadian employment standards in Lean 4, and the test cases for libraries in other languages.

* The laws decide every rule. A guide explains a law. Where they disagree, follow the law and add the
  difference to `docs/sources.md`.
* Never guess a rate or a rule. If a source wasn't read, refuse the request with an error.
* Never use `sorry` or `native_decide`.
* Use integers. Money is in cents and time is in minutes.
* `vectors/*.jsonl`, except `errors.jsonl`, and `vectors/rules.json` are written by `scripts/export_vectors.py`.
  Don't edit them.
* Before a commit: `lake build`, `python3 scripts/export_vectors.py`, `python3 scripts/test_oracle.py`.
