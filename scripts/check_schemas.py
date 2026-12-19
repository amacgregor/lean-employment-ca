#!/usr/bin/env python3
"""Checks the files in vectors/ against schema/, and the request fields in each schema against those that the
oracle takes.

    lake build oracle && uv run --no-project --with jsonschema python scripts/check_schemas.py
"""
import json, pathlib, subprocess, sys
from jsonschema import Draft202012Validator

ROOT = pathlib.Path(__file__).resolve().parent.parent
out = subprocess.run([ROOT / ".lake/build/bin/oracle", "fields"], capture_output=True, text=True, check=True).stdout
fields = json.loads(out)
schema = {}
for mode in [m for m in fields if "." not in m]:
    for part in ("request", "result"):
        s = json.loads((ROOT / f"schema/{mode}-{part}.schema.json").read_text())
        Draft202012Validator.check_schema(s)
        schema[mode, part] = Draft202012Validator(s)


def same(where, accepted, written):
    if set(accepted) != set(written):
        sys.exit(f"the oracle and {where} do not have the same fields: {sorted(set(accepted) ^ set(written))}")


for (mode, part), v in schema.items():
    if part == "request":
        same(f"schema/{mode}-request.schema.json", fields[mode], v.schema["properties"])
roe = schema["roe", "request"].schema["properties"]
for part in ("periods", "payments"):
    same(f"{part} in schema/roe-request.schema.json", fields["roe." + part], roe[part]["items"]["properties"])
extra = sorted(p.name for p in (ROOT / "schema").glob("*.json") if tuple(p.name[:-12].rsplit("-", 1)) not in schema)
if extra:
    sys.exit(f"schema/ has files for no mode: {extra}")


def check(mode, part, value, where):
    for e in schema[mode, part].iter_errors(value):
        sys.exit(f"{where}: {e.json_path}: {e.message[:300]}")


n = 0
for f in sorted((ROOT / "vectors").glob("*.jsonl")):
    for i, line in enumerate(f.read_text().splitlines(), 1):
        v, where = json.loads(line), f"{f.name}, line {i}"
        n += 1
        if f.name == "errors.jsonl":
            check(v["mode"], "result", {"error": v["error"]}, where)
        else:
            check(f.stem, "request", v["request"], where)
            check(f.stem, "result", v["result"], where)
print(n, "lines match the schemas of", len(schema) // 2, "modes")
