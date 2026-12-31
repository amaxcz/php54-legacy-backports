#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
tarballs=$(cd "$1" && pwd)
patched=$(cd "$2" && pwd)
expected=$(cat "$repo/patched-source.sha")
if [[ "$(git -C "$patched" rev-parse HEAD)" != "$expected" ]]; then
  echo "Expected patched-source revision $expected" >&2
  exit 1
fi

conflicts=$(awk 'NR == 1 { sum[$2] = $1; next }
  $2 in sum && sum[$2] != $1 { print $2 }
  !($2 in sum) { sum[$2] = $1 }
' "$tarballs/SHA256SUMS")
if [[ -n "$conflicts" ]]; then
  printf 'Conflicting tarball checksum entries: %s\n' "$conflicts" >&2
  exit 1
fi
(cd "$tarballs" && sha256sum -c SHA256SUMS)

mkdir -p "$repo/../tmp"
scratch_root=$(cd "$repo/../tmp" && pwd)
scratch=$(mktemp -d "$scratch_root/verify-patched-source.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
tar -xzf "$tarballs/php5_5.4.45.orig.tar.gz" -C "$scratch"
source_dir="$scratch/php-5.4.45"
tar -xzf "$tarballs/php5_5.4.45-0+deb7u30.debian.tar.gz" -C "$source_dir"

"$repo/scripts/apply-patch-series.sh" "$source_dir/debian/patches" "$source_dir" >/dev/null
"$repo/scripts/apply-patch-series.sh" "$repo/patches/php5" "$source_dir" >/dev/null

# Keep debian/ separate from the upstream C source snapshot.
rm -rf "$source_dir/debian"
if [[ -f "$patched/README.md" ]]; then
  cp "$patched/README.md" "$source_dir/README.md"
fi
find "$source_dir" -type d -empty -delete

# Git's ident attribute expands $Id$ to each blob's current object ID on
# checkout. Compare the source content without that checkout-only expansion.
normalize_ident_expansions() {
  python3 - "$1" <<'PY'
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])
attributes = root / ".gitattributes"
if not attributes.is_file():
    sys.exit(0)

pattern = re.compile(rb"\$Id: [^$\r\n]* \$")
for line in attributes.read_text(encoding="utf-8", errors="replace").splitlines():
    fields = line.split()
    if not fields or fields[0].startswith("#") or "ident" not in fields[1:]:
        continue
    path = root / fields[0].lstrip("/")
    if path.is_file():
        data = path.read_bytes()
        normalized = pattern.sub(b"$Id$", data)
        if normalized != data:
            path.write_bytes(normalized)
PY
}

normalize_ident_expansions "$source_dir"
normalize_ident_expansions "$patched"
diff -qr --exclude=.git "$source_dir" "$patched"
printf 'The zero-fuzz patch series matches %s\n' "$expected"
