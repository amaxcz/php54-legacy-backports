#!/usr/bin/env python3
"""Summarize PHPT + ASan/UBSan/TSan/Valgrind logs and enforce zero new sanitizer errors."""
from __future__ import annotations

import argparse
import pathlib
import re
import sys


def load_ubsan_baseline(path: pathlib.Path | None) -> set[str]:
    if not path or not path.is_file():
        return set()
    return {
        line.strip()
        for line in path.read_text(encoding="utf-8", errors="replace").splitlines()
        if line.strip() and not line.strip().startswith("#")
    }


def extract_phpt_stats(text: str) -> dict[str, int]:
    stats: dict[str, int] = {}
    for key in ("Tests passed", "Tests failed", "Tests skipped", "Expected fail"):
        m = re.findall(rf"^{re.escape(key)}\s*:\s*(\d+)", text, re.M)
        if m:
            stats[key] = sum(int(x) for x in m)
    return stats


def normalize_ubsan(line: str) -> str:
    # Strip build path prefix so baseline keys stay portable across runners.
    m = re.search(r"([^\s:]+\.[ch]:\d+:\d+:\s+runtime error:\s+.+)$", line)
    if m:
        entry = m.group(1)
        entry = re.sub(r"^.*?/(Zend|main|ext|sapi|TSRM|zendopcache-[^/]+|apcu-[^/]+|igbinary-[^/]+)/", r"\1/", entry)
        return entry
    return line.strip()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out-dir", required=True)
    ap.add_argument("--lane", required=True)
    ap.add_argument("--ubsan-baseline", default="")
    ap.add_argument("logs", nargs="+")
    args = ap.parse_args()

    out_dir = pathlib.Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    baseline = load_ubsan_baseline(pathlib.Path(args.ubsan_baseline) if args.ubsan_baseline else None)

    asan_blocks: list[str] = []
    tsan_blocks: list[str] = []
    ubsan_unique: dict[str, int] = {}
    valgrind_errors = 0
    combined_stats: dict[str, int] = {}

    for log_arg in args.logs:
        p = pathlib.Path(log_arg)
        if not p.is_file():
            continue
        lines = p.read_text(encoding="utf-8", errors="replace").splitlines()
        stats = extract_phpt_stats("\n".join(lines))
        for k, v in stats.items():
            combined_stats[k] = combined_stats.get(k, 0) + v

        i = 0
        while i < len(lines):
            line = lines[i]
            if "ERROR: AddressSanitizer" in line or "ERROR: LeakSanitizer" in line:
                asan_blocks.append("\n".join(lines[i : i + 25]))
                i += 25
                continue
            if "WARNING: ThreadSanitizer" in line:
                tsan_blocks.append("\n".join(lines[i : i + 25]))
                i += 25
                continue
            if ": runtime error: " in line:
                key = normalize_ubsan(line)
                ubsan_unique[key] = ubsan_unique.get(key, 0) + 1
            m_vg = re.search(r"ERROR SUMMARY:\s+(\d+)\s+errors", line)
            if m_vg:
                valgrind_errors += int(m_vg.group(1))
            i += 1

    (out_dir / "asan-errors.txt").write_text("\n---\n".join(asan_blocks) + ("\n" if asan_blocks else ""), encoding="utf-8")
    (out_dir / "tsan-warnings.txt").write_text("\n---\n".join(tsan_blocks) + ("\n" if tsan_blocks else ""), encoding="utf-8")
    ubsan_lines = [f"{cnt}x {k}" for k, cnt in sorted(ubsan_unique.items())]
    (out_dir / "ubsan-unique.txt").write_text("\n".join(ubsan_lines) + ("\n" if ubsan_lines else ""), encoding="utf-8")

    new_ubsan = sorted(k for k in ubsan_unique if k not in baseline)

    summary_lines = [
        f"### Sanitizer lane: `{args.lane}`",
        "",
        f"- PHPT passed: `{combined_stats.get('Tests passed', 0)}`, failed: `{combined_stats.get('Tests failed', 0)}`, skipped: `{combined_stats.get('Tests skipped', 0)}`",
        f"- ASan errors: `{len(asan_blocks)}`",
        f"- TSan warnings: `{len(tsan_blocks)}`",
        f"- UBSan unique: `{len(ubsan_unique)}` (new vs baseline: `{len(new_ubsan)}`)",
        f"- Valgrind errors: `{valgrind_errors}`",
    ]
    if new_ubsan:
        summary_lines.append("")
        summary_lines.append("New UBSan findings:")
        for item in new_ubsan[:20]:
            summary_lines.append(f"- `{item}`")

    summary_text = "\n".join(summary_lines) + "\n"
    (out_dir / "summary.md").write_text(summary_text, encoding="utf-8")
    print(summary_text)

    failed = bool(asan_blocks or tsan_blocks or new_ubsan or valgrind_errors)
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
