#!/usr/bin/env python3
"""No-network Circles invariant scan: strong-params, auth skip, SQL #{}, migrations, job retry_on."""
from __future__ import annotations

import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MASS = re.compile(
    r"\.(?:create|create!|update|update!|assign_attributes|update_columns)\(\s*params\["
)
SKIP_AUTH = re.compile(r"skip_before_action\s+:authenticate(?:_user|_or_bypass)?\b")
SQL_INTERP = re.compile(
    r"(?:\.where|\.execute|find_by_sql|Arel\.sql)\s*\(\s*(?:%[qQiIwW]?[(\[{]|[\"']).*?#\{", re.S
)
MIG_DANGER = re.compile(r"\b(?:drop_table|remove_column|remove_reference|change_column)\b")
MIG_SQL = re.compile(r"\bexecute\s*\(.*?#\{", re.S)
RETRY = re.compile(r"\bretry_on\s+(?:StandardError|Exception)\b")


def changed_ruby(base: str | None) -> list[Path]:
    if not base:
        rels = [p.relative_to(ROOT) for p in (ROOT / "app").rglob("*.rb")]
        rels += [p.relative_to(ROOT) for p in (ROOT / "db/migrate").glob("*.rb")]
        return [p for p in rels if (ROOT / p).is_file()]
    out = subprocess.check_output(
        ["git", "diff", "--name-only", "--diff-filter=ACMR", f"{base}...HEAD"],
        cwd=ROOT, text=True,
    )
    return [Path(p) for p in out.splitlines() if p.endswith(".rb") and (ROOT / p).is_file()]


def scan(rel: Path) -> list[str]:
    t, s, h = (ROOT / rel).read_text(encoding="utf-8"), str(rel), []
    if s.startswith("app/controllers/") and MASS.search(t):
        h.append(f"[strong-params] {rel}: mass-assign from params[...] without permit")
    if s.startswith("app/controllers/") and SKIP_AUTH.search(t):
        h.append(f"[authz] {rel}: skips Devise/authenticate gate")
    if SQL_INTERP.search(t):
        h.append(f"[sql] {rel}: interpolated SQL string (#{{}})")
    if s.startswith("db/migrate/") and MIG_DANGER.search(t):
        h.append(f"[migration] {rel}: drop/remove/change_column — confirm safe")
    if s.startswith("db/migrate/") and MIG_SQL.search(t):
        h.append(f"[migration] {rel}: execute with #{{}} interpolation")
    if s.startswith("app/jobs/") and RETRY.search(t):
        h.append(f"[job] {rel}: retry_on StandardError/Exception needs idempotency")
    return h


def main() -> int:
    base = os.environ.get("DIFF_BASE") or None
    files = changed_ruby(base)
    print(f"Scanning {len(files)} Ruby file(s)" + (f" vs {base}" if base else " (full tree)"))
    findings = [f for rel in files for f in scan(rel)]
    if not findings:
        print("CLEAN"); return 0
    print("FLAGGED"); print("\n".join(f"- {f}" for f in findings)); return 1


if __name__ == "__main__":
    sys.exit(main())
