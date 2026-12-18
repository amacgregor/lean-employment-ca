#!/usr/bin/env python3
"""Compute and validate project readiness from docs/readiness.json."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

VALID_STATUSES = ("done", "n/a", "open", "deferred", "out-of-scope")
NOTE_REQUIRED_STATUSES = ("open", "deferred", "out-of-scope")


def default_readiness_path() -> Path:
    return Path(__file__).resolve().parent.parent / "docs" / "readiness.json"


def load_readiness(path: Path) -> dict:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        sys.exit(f"error: {path} not found")
    except json.JSONDecodeError as exc:
        sys.exit(f"error: invalid JSON in {path}: {exc}")


def validate(data: dict) -> list[str]:
    errors: list[str] = []

    if data.get("schemaVersion") != 1:
        errors.append("schemaVersion must be 1")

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

    active = data.get("activeDomain")
    if active is not None and active not in domain_ids:
        errors.append(f"activeDomain {active!r} does not match any domain id")

    return errors


def tally(items: list[dict]) -> dict:
    counts = {s: 0 for s in VALID_STATUSES}
    for item in items:
        counts[item["status"]] += 1
    ready = counts["done"] + counts["n/a"]
    denom = len(items) - counts["out-of-scope"]
    pct = 100.0 if denom == 0 else (ready / denom) * 100.0
    return {
        "counts": counts,
        "ready": ready,
        "denominator": denom,
        "percent": round(pct, 1),
    }


def summarize(data: dict) -> dict:
    all_items: list[dict] = []
    domain_rows = []
    for domain in data["domains"]:
        items = domain["items"]
        all_items.extend(items)
        stats = tally(items)
        domain_rows.append(
            {
                "id": domain["id"],
                "name": domain["name"],
                "active": domain["id"] == data.get("activeDomain"),
                "gatePassed": stats["counts"]["open"] == 0,
                **stats,
            }
        )

    dim_rows = []
    for dim in data["dimensions"]:
        dim_items = [i for i in all_items if i["dimension"] == dim]
        dim_rows.append({"dimension": dim, **tally(dim_items)})

    return {
        "project": data["project"],
        "activeDomain": data.get("activeDomain"),
        "overall": tally(all_items),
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


def print_report(data: dict, summary: dict, show_all_open: bool) -> None:
    overall = summary["overall"]
    active = summary["activeDomain"]
    print(f"Project: {summary['project']}")
    print(
        f"Overall readiness: {overall['percent']:.1f}% "
        f"({overall['ready']}/{overall['denominator']} in-scope items; "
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
            ["Domain", "Score", "Ready", "Open", "Deferred", "Excluded", "Gate"],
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
                f"{d['percent']:.1f}%",
                f"{d['ready']}/{d['denominator']}",
                str(d["counts"]["open"]),
                str(d["counts"]["deferred"]),
            ]
        )

    print(
        format_table(
            ["Dimension", "Score", "Ready", "Open", "Deferred"],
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
            print(
                f"  - [{did} / {item['scope']} / {item['dimension']}] "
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
    parser.add_argument(
        "--check",
        action="store_true",
        help="Validate docs/readiness.json schema and exit non-zero on errors.",
    )
    parser.add_argument(
        "--gate",
        nargs="?",
        const="__active__",
        default=None,
        metavar="DOMAIN_ID",
        help="Exit non-zero if DOMAIN_ID (or activeDomain) has any open items.",
    )
    parser.add_argument(
        "--all-open",
        action="store_true",
        help="List all open items across every domain.",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="Print machine-readable JSON summary.",
    )
    args = parser.parse_args()

    data = load_readiness(args.file)
    errors = validate(data)
    if errors:
        for err in errors:
            print(f"validation error: {err}", file=sys.stderr)
        return 1

    summary = summarize(data)

    if args.check:
        overall = summary["overall"]
        print(
            f"readiness.json OK: {summary['project']} — "
            f"{overall['percent']:.1f}% ({overall['ready']}/{overall['denominator']}, "
            f"{overall['counts']['open']} open)"
        )
        return 0

    if args.gate is not None:
        target = data.get("activeDomain") if args.gate == "__active__" else args.gate
        if not target:
            print("gate error: no activeDomain set and no DOMAIN_ID given", file=sys.stderr)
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
