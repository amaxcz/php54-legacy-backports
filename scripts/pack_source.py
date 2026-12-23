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


def load_members(branch: str, include_tests: bool = False):
    raw_tar = subprocess.check_output(["git", "archive", "--format=tar", branch])
    skip = tuple(d for d in SKIP_PREFIXES if not (include_tests and d == "tests/"))
    items = []
    with tarfile.open(fileobj=io.BytesIO(raw_tar), mode="r:") as tf:
        for m in sorted((x for x in tf.getmembers() if x.isfile()), key=lambda x: x.name):
            name = m.name
            if any(name.startswith(d) for d in skip):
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


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--branch", default="patched-source", help="Git ref/branch to pack (default: patched-source)")
    parser.add_argument("--out", default="work/php-5.4.45-patched-source.txt", help="Single output .txt path")
    parser.add_argument("--split-dir", default="work/audit-bundles", help="Directory for grouped .txt bundles")
    parser.add_argument("--split", action="store_true", help="Write 4 grouped bundles into --split-dir instead of 1 file")
    parser.add_argument("--include-tests", action="store_true", help="Include tests/ files")
    args = parser.parse_args()

    items = load_members(args.branch, include_tests=args.include_tests)
    if args.split:
        for filename, pred in GROUPS.items():
            subset = [(n, t) for n, t in items if pred(n)]
            count = write_bundle(subset, os.path.join(args.split_dir, filename))
            print(f"Wrote {count} files -> {os.path.join(args.split_dir, filename)}")
    else:
        count = write_bundle(items, args.out)
        print(f"Wrote {count} files -> {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
