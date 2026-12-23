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

scratch=$(mktemp -d)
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
diff -qr --exclude=.git "$source_dir" "$patched"
printf 'The zero-fuzz patch series matches %s\n' "$expected"
