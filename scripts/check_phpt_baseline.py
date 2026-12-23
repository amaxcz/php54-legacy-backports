#!/usr/bin/env python3
"""Compare a PHPT run log against tests/phpt-baseline.txt to fail on new regressions."""
from __future__ import annotations

import pathlib
import re
import sys


def load_baseline(path: pathlib.Path) -> set[str]:
    entries = set()
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        entries.add(line)
    return entries


def load_failures(log_path: pathlib.Path) -> set[str]:
    text = log_path.read_text(encoding="utf-8", errors="replace")
    m = re.search(r"\nFAILED TEST SUMMARY\n-+\n(.*?)\n=+", text, re.S)
    if not m:
        return set()
    return {
        pm.group(1)
        for line in m.group(1).splitlines()
        if (pm := re.search(r"\[([^\]]+\.phpt)\]", line.strip()))
    }


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: check_phpt_baseline.py PHPT_LOG BASELINE_FILE", file=sys.stderr)
        return 2
    log_path = pathlib.Path(sys.argv[1])
    baseline_path = pathlib.Path(sys.argv[2])
    failures = load_failures(log_path)
    baseline = load_baseline(baseline_path)

    regressions = sorted(failures - baseline)
    fixed = sorted(baseline - failures)

    print(f"PHPT failures: {len(failures)} (baseline: {len(baseline)})")
    if fixed:
        print(f"Newly passing ({len(fixed)}):")
        for p in fixed:
            print(f"  + {p}")
    if regressions:
        print(f"NEW REGRESSIONS ({len(regressions)}):", file=sys.stderr)
        for p in regressions:
            print(f"  - {p}", file=sys.stderr)
        return 1
    print("No new PHPT regressions.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
