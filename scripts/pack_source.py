#!/usr/bin/env python3
"""Pack the patched PHP 5.4 source tree into single or grouped .txt files for code/security review."""

import argparse
import io
import os
import subprocess
import sys
import tarfile

CODE_EXTS = (".c", ".h", ".re", ".l", ".y")
SKIP_PREFIXES = (
    "docs/",
    "build/",
    "win32/",
    "netware/",
    "tests/",
    "pear/",
    "travis/",
)

# Large generated/data tables and unused bundled amalgamations skipped for review bundles.
SKIP_FILES = (
    "ext/date/lib/timezonedb.h",
    "ext/fileinfo/data_file.c",
    "ext/sqlite3/libsqlite/sqlite3.c",
)

GROUPS = {
    "01-sapi-apache-cgi-fpm.txt": lambda p: p.startswith("sapi/"),
    "02-core-zend-main-tsrm.txt": lambda p: p.startswith(("Zend/", "main/", "TSRM/")),
    "03-ext-standard-soap-phar-session.txt": lambda p: p.startswith(
        ("ext/standard/", "ext/soap/", "ext/phar/", "ext/session/", "ext/filter/")
    ),
    "04-ext-other.txt": lambda p: p.startswith("ext/")
    and not p.startswith(
        ("ext/standard/", "ext/soap/", "ext/phar/", "ext/session/", "ext/filter/")
    ),
}


INFRA_GROUPS = {
    "01-workflows-and-scripts.txt": lambda p: p.startswith((".github/", "scripts/", "tests/")),
    "02-patches-php5.txt": lambda p: p.startswith("patches/"),
    "03-config-docs-packaging.txt": lambda p: not p.startswith((".github/", "scripts/", "tests/", "patches/")),
}


def load_members(branch: str, include_tests: bool = False, code_only: bool = True):
    raw_tar = subprocess.check_output(["git", "archive", "--format=tar", branch])
    skip = tuple(d for d in SKIP_PREFIXES if not (include_tests and d == "tests/"))
    items = []
    with tarfile.open(fileobj=io.BytesIO(raw_tar), mode="r:") as tf:
        for m in sorted((x for x in tf.getmembers() if x.isfile()), key=lambda x: x.name):
            name = m.name
            if code_only:
                if any(name.startswith(d) for d in skip) or name in SKIP_FILES:
                    continue
                if not name.endswith(CODE_EXTS):
                    continue
            fobj = tf.extractfile(m)
            if fobj is None:
                continue
            data = fobj.read()
            if b"\x00" in data:
                continue
            try:
                text = data.decode("utf-8")
            except UnicodeDecodeError:
                text = data.decode("latin-1")
            items.append((name, text))
    return items


def write_bundle(items, out_path: str) -> int:
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    with open(out_path, "w", encoding="utf-8", errors="replace") as out:
        for name, text in items:
            out.write("=" * 80 + "\n")
            out.write(f"FILE: {name}\n")
            out.write("=" * 80 + "\n")
            out.write(text)
            if not text.endswith("\n"):
                out.write("\n")
            out.write("\n")
    return len(items)


def write_chunked_bundle(items, base_path: str, max_bytes: int) -> list[tuple[str, int, int]]:
    if not max_bytes or not items:
        count = write_bundle(items, base_path)
        return [(base_path, count, os.path.getsize(base_path))]
    chunks = []
    cur = []
    cur_size = 0
    for name, text in items:
        entry_len = len(text.encode("utf-8", errors="replace")) + len(name) + 170
        if cur and cur_size + entry_len > max_bytes:
            chunks.append(cur)
            cur = []
            cur_size = 0
        cur.append((name, text))
        cur_size += entry_len
    if cur:
        chunks.append(cur)
    if len(chunks) == 1:
        count = write_bundle(chunks[0], base_path)
        return [(base_path, count, os.path.getsize(base_path))]
    stem, ext = os.path.splitext(base_path)
    results = []
    for idx, ch in enumerate(chunks, 1):
        out_path = f"{stem}-part{idx:02d}{ext}"
        count = write_bundle(ch, out_path)
        results.append((out_path, count, os.path.getsize(out_path)))
    return results


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--branch", default="patched-source", help="Git ref/branch to pack (default: patched-source)")
    parser.add_argument("--out", default="work/php-5.4.45-patched-source.txt", help="Single output .txt path")
    parser.add_argument("--split-dir", default="work/audit-bundles", help="Directory for grouped .txt bundles")
    parser.add_argument("--split", action="store_true", help="Write 4 grouped source bundles into --split-dir instead of 1 file")
    parser.add_argument("--infra-branch", default="main", help="Git ref/branch for infrastructure & patches (default: main)")
    parser.add_argument("--with-infra", action="store_true", help="Also pack infrastructure & patches separately into <split-dir>/infra/ and sources into <split-dir>/source/")
    parser.add_argument("--max-mb", type=float, default=0.0, help="Split each bundle into -partNN.txt chunks up to this size in MiB (0 = no split)")
    parser.add_argument("--include-tests", action="store_true", help="Include tests/ files")
    args = parser.parse_args()
    max_bytes = int(args.max_mb * 1024 * 1024) if args.max_mb > 0 else 0

    items = load_members(args.branch, include_tests=args.include_tests)
    if args.with_infra:
        src_dir = os.path.join(args.split_dir, "source")
        infra_dir = os.path.join(args.split_dir, "infra")
        for filename, pred in GROUPS.items():
            subset = [(n, t) for n, t in items if pred(n)]
            for out_path, count, sz in write_chunked_bundle(subset, os.path.join(src_dir, filename), max_bytes):
                print(f"Wrote {count} source files ({sz/1024/1024:.2f} MiB) -> {out_path}")
        infra_items = load_members(args.infra_branch, code_only=False)
        for filename, pred in INFRA_GROUPS.items():
            subset = [(n, t) for n, t in infra_items if pred(n)]
            for out_path, count, sz in write_chunked_bundle(subset, os.path.join(infra_dir, filename), max_bytes):
                print(f"Wrote {count} infra files ({sz/1024:.0f} KiB) -> {out_path}")
    elif args.split:
        for filename, pred in GROUPS.items():
            subset = [(n, t) for n, t in items if pred(n)]
            for out_path, count, sz in write_chunked_bundle(subset, os.path.join(args.split_dir, filename), max_bytes):
                print(f"Wrote {count} files ({sz/1024/1024:.2f} MiB) -> {out_path}")
    else:
        for out_path, count, sz in write_chunked_bundle(items, args.out, max_bytes):
            print(f"Wrote {count} files ({sz/1024/1024:.2f} MiB) -> {out_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
