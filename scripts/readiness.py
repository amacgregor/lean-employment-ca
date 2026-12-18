#!/usr/bin/env python3
"""Compute and validate project readiness from docs/readiness.json."""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

VALID_STATUSES = ("done", "n/a", "open", "deferred", "out-of-scope")
NOTE_REQUIRED_STATUSES = ("open", "deferred", "out-of-scope")


def default_readiness_path() -> Path:
    return Path(__file__).resolve().parent.parent / "docs" / "readiness.json"


def repo_root_for(readiness_path: Path) -> Path:
    parent = readiness_path.resolve().parent
    if parent.name == "docs":
        return parent.parent
    return parent


def load_readiness(path: Path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        sys.exit(f"error: {path} not found")
    except json.JSONDecodeError as exc:
        sys.exit(f"error: invalid JSON in {path}: {exc}")


def check_evidence(
    evidence: list[str],
    iprefix: str,
    repo_root: Path,
    file_cache: dict[Path, str],
) -> list[str]:
    errors: list[str] = []
    for edx, entry in enumerate(evidence):
        if not isinstance(entry, str) or not entry.strip():
            errors.append(f"{iprefix}.evidence[{edx}] must be a non-empty string")
            continue
        if ":" in entry:
            rel_path, symbol = entry.split(":", 1)
        else:
            rel_path, symbol = entry, None

        target = repo_root / rel_path
        if not target.exists():
            errors.append(f"{iprefix}.evidence[{edx}] path not found: {rel_path}")
            continue

        if symbol is not None:
            if not symbol.strip():
                errors.append(f"{iprefix}.evidence[{edx}] has empty symbol after ':'")
                continue
            if not target.is_file():
                errors.append(
                    f"{iprefix}.evidence[{edx}] cannot check symbol in non-file: {rel_path}"
                )
                continue
            if target not in file_cache:
                try:
                    file_cache[target] = target.read_text(encoding="utf-8")
                except OSError as exc:
                    errors.append(
                        f"{iprefix}.evidence[{edx}] could not read {rel_path}: {exc}"
                    )
                    continue
            text = file_cache[target]
            if re.fullmatch(r"[A-Za-z0-9_'.]+", symbol):
                found = re.search(rf"(?<![A-Za-z0-9_']){re.escape(symbol)}(?![A-Za-z0-9_'])", text) is not None
            else:
                found = symbol in text
            if not found:
                errors.append(
                    f"{iprefix}.evidence[{edx}] symbol {symbol!r} not found in {rel_path}"
                )
    return errors


def validate(data, repo_root: Path) -> list[str]:
    if not isinstance(data, dict):
        return ["root JSON value must be an object"]

    errors: list[str] = []

    if data.get("schemaVersion") not in (1, 2):
        errors.append("schemaVersion must be 1 or 2")

    project = data.get("project")
    if not isinstance(project, str) or not project.strip():
        errors.append("project must be a non-empty string")

    dimensions = data.get("dimensions")
    if (
        not isinstance(dimensions, list)
        or not dimensions
        or not all(isinstance(d, str) and d.strip() for d in dimensions)
    ):
        errors.append("dimensions must be a non-empty list of strings")
        dimensions = []
    elif len(set(dimensions)) != len(dimensions):
        errors.append("dimensions must not contain duplicates")

    domains = data.get("domains")
    if not isinstance(domains, list) or not domains:
        errors.append("domains must be a non-empty list")
        return errors

    domain_ids: set[str] = set()
    item_ids: set[str] = set()
    file_cache: dict[Path, str] = {}

    for idx, domain in enumerate(domains):
        prefix = f"domains[{idx}]"
        if not isinstance(domain, dict):
            errors.append(f"{prefix} must be an object")
            continue

        did = domain.get("id")
        if not isinstance(did, str) or not did.strip():
            errors.append(f"{prefix}.id must be a non-empty string")
        elif did in domain_ids:
            errors.append(f"duplicate domain id: {did}")
        else:
            domain_ids.add(did)

        dname = domain.get("name")
        if not isinstance(dname, str) or not dname.strip():
            errors.append(f"{prefix}.name must be a non-empty string")

        items = domain.get("items")
        if not isinstance(items, list) or not items:
            errors.append(f"{prefix}.items must be a non-empty list")
            continue

        for jdx, item in enumerate(items):
            iprefix = f"{prefix}.items[{jdx}]"
            if not isinstance(item, dict):
                errors.append(f"{iprefix} must be an object")
                continue

            iid = item.get("id")
            if not isinstance(iid, str) or not iid.strip():
                errors.append(f"{iprefix}.id must be a non-empty string")
            elif iid in item_ids:
                errors.append(f"duplicate item id: {iid}")
            else:
                item_ids.add(iid)

            for field in ("scope", "title"):
                val = item.get(field)
                if not isinstance(val, str) or not val.strip():
                    errors.append(f"{iprefix}.{field} must be a non-empty string")

            dim = item.get("dimension")
            if dim not in dimensions:
                errors.append(f"{iprefix}.dimension {dim!r} not in {dimensions}")

            weight = item.get("weight", 1)
            if isinstance(weight, bool) or not isinstance(weight, int) or weight < 1:
                errors.append(f"{iprefix}.weight must be an integer >= 1")

            status = item.get("status")
            if status not in VALID_STATUSES:
                errors.append(
                    f"{iprefix}.status {status!r} not in {list(VALID_STATUSES)}"
                )
            elif status in NOTE_REQUIRED_STATUSES:
                note = item.get("note")
                if not isinstance(note, str) or not note.strip():
                    errors.append(
                        f"{iprefix}.note is required when status is {status!r}"
                    )

            evidence = item.get("evidence")
            if evidence is not None:
                if not isinstance(evidence, list):
                    errors.append(f"{iprefix}.evidence must be a list of strings")
                else:
                    errors.extend(
                        check_evidence(evidence, iprefix, repo_root, file_cache)
                    )

    active = data.get("activeDomain")
    if active is not None and active not in domain_ids:
        errors.append(f"activeDomain {active!r} does not match any domain id")

    return errors


def tally_items(items: list[dict]) -> dict:
    counts = {s: 0 for s in VALID_STATUSES}
    ready_weight = 0
    denom_weight = 0
    for item in items:
        status = item["status"]
        weight = item.get("weight", 1)
        counts[status] += 1
        if status != "out-of-scope":
            denom_weight += weight
            if status in ("done", "n/a"):
                ready_weight += weight
    ready = counts["done"] + counts["n/a"]
    denom = len(items) - counts["out-of-scope"]
    pct = None if denom_weight == 0 else round((ready_weight / denom_weight) * 100.0, 1)
    return {
        "counts": counts,
        "ready": ready,
        "denominator": denom,
        "readyWeight": ready_weight,
        "denominatorWeight": denom_weight,
        "percent": pct,
    }


def summarize(data: dict) -> dict:
    dimensions: list[str] = data["dimensions"]
    all_items: list[dict] = []
    domain_rows = []

    for domain in data["domains"]:
        items = domain["items"]
        all_items.extend(items)
        raw = tally_items(items)

        per_dim: dict[str, float | None] = {}
        active_dim_scores: list[float] = []
        for dim in dimensions:
            dim_items = [i for i in items if i["dimension"] == dim]
            dim_stats = tally_items(dim_items)
            per_dim[dim] = dim_stats["percent"]
            if dim_stats["percent"] is not None:
                active_dim_scores.append(dim_stats["percent"])

        domain_pct = (
            100.0
            if not active_dim_scores
            else round(sum(active_dim_scores) / len(active_dim_scores), 1)
        )

        domain_rows.append(
            {
                "id": domain["id"],
                "name": domain["name"],
                "active": domain["id"] == data.get("activeDomain"),
                "gatePassed": raw["counts"]["open"] == 0,
                "percent": domain_pct,
                "dimensionScores": per_dim,
                "counts": raw["counts"],
                "ready": raw["ready"],
                "denominator": raw["denominator"],
            }
        )

    dim_rows = []
    for dim in dimensions:
        dim_items = [i for i in all_items if i["dimension"] == dim]
        stats = tally_items(dim_items)
        dim_rows.append({"dimension": dim, **stats})

    overall_raw = tally_items(all_items)
    overall_pct = (
        100.0
        if not domain_rows
        else round(sum(d["percent"] for d in domain_rows) / len(domain_rows), 1)
    )

    return {
        "project": data["project"],
        "activeDomain": data.get("activeDomain"),
        "overall": {
            "percent": overall_pct,
            "counts": overall_raw["counts"],
            "ready": overall_raw["ready"],
            "denominator": overall_raw["denominator"],
        },
        "domains": domain_rows,
        "dimensions": dim_rows,
    }


def format_table(headers: list[str], rows: list[list[str]], right_align: set[int]) -> str:
    widths = [len(h) for h in headers]
    for row in rows:
        for i, cell in enumerate(row):
            widths[i] = max(widths[i], len(cell))

    def fmt_row(row: list[str]) -> str:
        parts = []
        for i, cell in enumerate(row):
            if i in right_align:
                parts.append(cell.rjust(widths[i]))
            else:
                parts.append(cell.ljust(widths[i]))
        return "  ".join(parts)

    sep = "  ".join("-" * w for w in widths)
    lines = [fmt_row(headers), sep]
    lines.extend(fmt_row(r) for r in rows)
    return "\n".join(lines)


def fmt_pct(value: float | None) -> str:
    return "n/a" if value is None else f"{value:.1f}%"


def print_report(data: dict, summary: dict, show_all_open: bool) -> None:
    overall = summary["overall"]
    active = summary["activeDomain"]
    print(f"Project: {summary['project']}")
    print(
        f"Overall readiness: {overall['percent']:.1f}% "
        f"(dimension-balanced; {overall['ready']}/{overall['denominator']} items ready, "
        f"{overall['counts']['open']} open, "
        f"{overall['counts']['deferred']} deferred, "
        f"{overall['counts']['out-of-scope']} out-of-scope)"
    )
    if active:
        print(f"Active domain: {active}")
    print()

    domain_rows = []
    for d in summary["domains"]:
        marker = "* " if d["active"] else "  "
        gate = "PASS" if d["gatePassed"] else f"BLOCKED ({d['counts']['open']} open)"
        domain_rows.append(
            [
                f"{marker}{d['name']} ({d['id']})",
                f"{d['percent']:.1f}%",
                f"{d['ready']}/{d['denominator']}",
                str(d["counts"]["open"]),
                str(d["counts"]["deferred"]),
                str(d["counts"]["out-of-scope"]),
                gate,
            ]
        )

    print(
        format_table(
            ["Domain", "Score", "Items", "Open", "Deferred", "Excluded", "Gate"],
            domain_rows,
            {1, 2, 3, 4, 5},
        )
    )
    print()

    dim_rows = []
    for d in summary["dimensions"]:
        dim_rows.append(
            [
                d["dimension"],
                fmt_pct(d["percent"]),
                f"{d['ready']}/{d['denominator']}",
                str(d["counts"]["open"]),
                str(d["counts"]["deferred"]),
            ]
        )

    print(
        format_table(
            ["Dimension", "Score", "Items", "Open", "Deferred"],
            dim_rows,
            {1, 2, 3, 4},
        )
    )

    domains_to_list = data["domains"] if show_all_open else [
        d for d in data["domains"] if d["id"] == active
    ]
    open_entries = []
    for d in domains_to_list:
        for item in d["items"]:
            if item["status"] == "open":
                open_entries.append((d["id"], item))

    if open_entries:
        heading = (
            "All open blockers:"
            if show_all_open
            else f"Open blockers in active domain ({active}):"
        )
        print(f"\n{heading}")
        for did, item in open_entries:
            w = item.get("weight", 1)
            print(
                f"  - [{did} / {item['scope']} / {item['dimension']} / w={w}] "
                f"{item['title']} ({item['id']})"
            )
            print(f"      {item['note']}")
    elif active and not show_all_open:
        print(f"\nActive domain ({active}) has no open blockers.")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Compute and validate project readiness from docs/readiness.json."
    )
    parser.add_argument(
        "--file",
        type=Path,
        default=default_readiness_path(),
        help="Path to readiness.json (default: docs/readiness.json)",
    )
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument(
        "--check",
        action="store_true",
        help="Validate docs/readiness.json schema and evidence pointers.",
    )
    mode.add_argument(
        "--gate",
        nargs="?",
        const="__active__",
        default=None,
        metavar="DOMAIN_ID",
        help="Exit non-zero if DOMAIN_ID (or activeDomain) has any open items.",
    )
    mode.add_argument(
        "--json",
        action="store_true",
        help="Print machine-readable JSON summary.",
    )
    parser.add_argument(
        "--all-open",
        action="store_true",
        help="List all open items across every domain (text report mode).",
    )
    args = parser.parse_args()

    data = load_readiness(args.file)
    errors = validate(data, repo_root_for(args.file))
    if errors:
        for err in errors:
            print(f"validation error: {err}", file=sys.stderr)
        return 1

    summary = summarize(data)

    if args.check:
        overall = summary["overall"]
        print(
            f"readiness.json OK: {summary['project']} — "
            f"{overall['percent']:.1f}% ({overall['ready']}/{overall['denominator']} items, "
            f"{overall['counts']['open']} open)"
        )
        return 0

    if args.gate is not None:
        target = data.get("activeDomain") if args.gate == "__active__" else args.gate
        if not target:
            print(
                "gate error: no activeDomain set and no DOMAIN_ID given",
                file=sys.stderr,
            )
            return 1
        matches = [d for d in summary["domains"] if d["id"] == target]
        if not matches:
            print(f"gate error: unknown domain {target!r}", file=sys.stderr)
            return 1
        domain = matches[0]
        if not domain["gatePassed"]:
            print(
                f"GATE BLOCKED: domain '{target}' has {domain['counts']['open']} open item(s).",
                file=sys.stderr,
            )
            for d in data["domains"]:
                if d["id"] == target:
                    for item in d["items"]:
                        if item["status"] == "open":
                            print(
                                f"  - [{item['scope']} / {item['dimension']}] "
                                f"{item['title']} ({item['id']}): {item['note']}",
                                file=sys.stderr,
                            )
            return 2
        print(f"GATE PASSED: domain '{target}' has 0 open items.")
        return 0

    if args.json:
        print(json.dumps(summary, indent=2))
        return 0

    print_report(data, summary, show_all_open=args.all_open)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
