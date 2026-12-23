#!/usr/bin/env python3
"""Consistency checks for security.csv, patch series, pins, and README counts."""
from __future__ import annotations

import csv
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def read_series(series_path: pathlib.Path) -> list[str]:
    entries = []
    for raw in series_path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        entries.append(line)
    return entries


def check_sha_pin(name: str, errors: list[str]) -> None:
    path = ROOT / name
    if not path.is_file():
        errors.append(f"Missing pin file: {name}")
        return
    value = path.read_text(encoding="utf-8").strip()
    if not re.fullmatch(r"[0-9a-f]{40}", value):
        errors.append(f"{name}: expected 40-char lowercase hex SHA, got {value!r}")


def check_series(rel_dir: str, errors: list[str]) -> list[str]:
    patch_dir = ROOT / rel_dir
    series_file = patch_dir / "series"
    if not series_file.is_file():
        errors.append(f"Missing series file: {rel_dir}/series")
        return []
    entries = read_series(series_file)
    if not entries:
        errors.append(f"Empty series file: {rel_dir}/series")
        return []
    seen: set[str] = set()
    for entry in entries:
        if entry in seen:
            errors.append(f"{rel_dir}/series: duplicate entry {entry}")
        seen.add(entry)
        p = patch_dir / entry
        if not p.is_file():
            errors.append(f"{rel_dir}/series: missing patch file {entry}")
    # Ensure no orphaned patch files exist outside series.
    on_disk = {
        str(p.relative_to(patch_dir))
        for p in patch_dir.rglob("*")
        if p.is_file() and p.name != "series"
    }
    orphans = sorted(on_disk - seen)
    for o in orphans:
        errors.append(f"{rel_dir}: file not listed in series: {o}")
    return entries


def check_security_csv(php_patches: list[str], errors: list[str]) -> None:
    csv_path = ROOT / "security.csv"
    if not csv_path.is_file():
        errors.append("Missing security.csv")
        return
    required_cols = {"id", "component", "status", "patch", "summary"}
    with csv_path.open(encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        if not reader.fieldnames:
            errors.append("security.csv has no header row")
            return
        missing = required_cols - set(reader.fieldnames)
        if missing:
            errors.append(f"security.csv missing columns: {sorted(missing)}")
            return
        patch_set = set(php_patches)
        for idx, row in enumerate(reader, start=2):
            cve_id = (row.get("id") or "").strip()
            status = (row.get("status") or "").strip()
            patch_ref = (row.get("patch") or "").strip()
            if not cve_id:
                errors.append(f"security.csv:{idx}: empty id")
            if status not in {"fixed", "not_affected", "deferred", "wontfix"}:
                errors.append(f"security.csv:{idx}: invalid status {status!r} for {cve_id}")
            if patch_ref and patch_ref not in patch_set:
                # Allow semicolon-separated list of patch names
                for part in [x.strip() for x in patch_ref.split(";") if x.strip()]:
                    if part not in patch_set:
                        errors.append(f"security.csv:{idx}: patch not in patches/php5/series: {part}")


def check_readme(php_patch_count: int, errors: list[str]) -> None:
    readme = ROOT / "README.md"
    if not readme.is_file():
        errors.append("Missing README.md")
        return
    text = readme.read_text(encoding="utf-8")
    m = re.search(r"patches/php5/` contains \*\*(\d+) patches\*\*", text)
    if not m:
        errors.append("README.md: missing `patches/php5/` contains **N patches** marker")
    elif int(m.group(1)) != php_patch_count:
        errors.append(
            f"README.md: patch count mismatch (README says {m.group(1)}, series has {php_patch_count})"
        )


def main() -> int:
    errors: list[str] = []
    check_sha_pin("upstream-tarballs.sha", errors)
    check_sha_pin("patched-source.sha", errors)
    php_patches = check_series("patches/php5", errors)
    check_security_csv(php_patches, errors)
    check_readme(len(php_patches), errors)

    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1
    print(f"Consistency checks passed: {len(php_patches)} patches in patches/php5/series")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
