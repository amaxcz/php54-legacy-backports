#!/usr/bin/env bash
# Builds the PHP 5.4.45 Debian 7 Wheezy package set inside the Wheezy chroot
# using the default system OpenSSL (--with-openssl=/usr).
set -euo pipefail

if [ "$#" -lt 3 ]; then
  echo "usage: $0 REPO_DIR TARBALLS_DIR DIST_DIR" >&2
  exit 2
fi

REPO_DIR=$(cd "$1" && pwd)
TARBALLS_DIR=$(cd "$2" && pwd)
DIST_DIR=$(cd "$3" && pwd)
BUILD_STAMP="${BUILD_STAMP:-$(date -u +%Y%m%d.%H%M)}"
BUILD_ROOT="/build/php54-wheezy"
SRC_DIR="$BUILD_ROOT/php-5.4.45"

rm -rf "$BUILD_ROOT"
mkdir -p "$BUILD_ROOT" "$DIST_DIR"

echo "==> Verifying upstream tarball checksums"
(cd "$TARBALLS_DIR" && sha256sum -c SHA256SUMS)

echo "==> Unpacking PHP 5.4.45 baseline"
tar -xzf "$TARBALLS_DIR/php5_5.4.45.orig.tar.gz" -C "$BUILD_ROOT"
tar -xzf "$TARBALLS_DIR/php5_5.4.45-0+deb7u30.debian.tar.gz" -C "$SRC_DIR"

echo "==> Applying Debian ELTS patch series (zero fuzz)"
"$REPO_DIR/scripts/apply-patch-series.sh" "$SRC_DIR/debian/patches" "$SRC_DIR"

echo "==> Applying php54-legacy-backports patch series (zero fuzz)"
"$REPO_DIR/scripts/apply-patch-series.sh" "$REPO_DIR/patches/php5" "$SRC_DIR"

echo "==> Applying Wheezy packaging patches"
for p in "$REPO_DIR"/packaging/wheezy/*.patch; do
  [ -f "$p" ] || continue
  echo "Applying $(basename "$p")"
  patch --batch --forward --fuzz=0 -p1 -d "$SRC_DIR" < "$p"
done
# Remove stale bundled 2003 zlib headers (ext/zlib/zconf.h has #warning and
# defines z_off_t as long instead of off_t); PHP links against system libz.
rm -f "$SRC_DIR/ext/zlib/zlib.h" "$SRC_DIR/ext/zlib/zconf.h"

echo "==> Updating debian/changelog for stamp $BUILD_STAMP"
CHANGELOG_DATE=$(date -R)
python "$REPO_DIR/scripts/prepend_debian_changelog.py" \
  "$SRC_DIR/debian/changelog" "$BUILD_STAMP" "$CHANGELOG_DATE" <<'EOF'
php5 (5.4.45-1+amaxcz.@STAMP@) wheezy-security; urgency=high

  * Rebuilt from reproducible php54-legacy-backports patch series (zero fuzz)
    against default system OpenSSL.

 -- Aleksey Maximov <amaxcz@users.noreply.github.com>  @DATE@

EOF

echo "==> Building Debian packages (serial, PHPT run isolated afterwards)"
(
  cd "$SRC_DIR"
  # Mark quilt patches as already applied so dpkg-buildpackage builds directly.
  mkdir -p .pc
  # Optional stricter SSP for GCC 4.7 (test separately before enabling):
  # DEB_CFLAGS_MAINT_APPEND="-fstack-protector-all" \
  DEB_LDFLAGS_MAINT_APPEND="-Wl,-z,now -Wl,-z,noexecstack" \
    DEB_BUILD_OPTIONS=nocheck dpkg-buildpackage -rfakeroot -us -uc -b -j4
  if command -v readelf >/dev/null 2>&1 && [ -f "$SRC_DIR/cli-build/sapi/cli/php" ]; then
    echo "==> Hardening check for php5-cli"
    readelf -d "$SRC_DIR/cli-build/sapi/cli/php" | grep -E 'BIND_NOW|FLAGS' || true
    readelf -lW "$SRC_DIR/cli-build/sapi/cli/php" | grep -E 'GNU_RELRO|GNU_STACK' || true
  fi
)

echo "==> Copying built packages to $DIST_DIR"
rm -f "$DIST_DIR"/*.deb "$DIST_DIR"/*.changes "$DIST_DIR"/SHA256SUMS
cp -a "$BUILD_ROOT"/*.deb "$BUILD_ROOT"/*.changes "$DIST_DIR/"
(cd "$DIST_DIR" && sha256sum ./*.deb > SHA256SUMS)
if [ -x "$REPO_DIR/scripts/verify_package_stack.sh" ]; then
  "$REPO_DIR/scripts/verify_package_stack.sh" "$DIST_DIR" "$BUILD_STAMP"
fi

echo "==> Building Wave-1 PECL packages (Zend OPcache, igbinary, APCu) against built php5-dev"
if [ -x "$REPO_DIR/scripts/build_wheezy_pecl.sh" ]; then
  "$REPO_DIR/scripts/build_wheezy_pecl.sh" "$REPO_DIR" "$TARBALLS_DIR" "$DIST_DIR"
fi

# Temporarily disabled: run only the OPcache-enabled PHPT suite after building all addons.
# echo "==> Running isolated PHPT suite against freshly built CLI (without OPcache)"
# PHPT_PLAIN_LOG="$DIST_DIR/phpt-plain-results.txt"
# "$REPO_DIR/scripts/run_phpt_tests.sh" \
#   "$SRC_DIR" \
#   "$SRC_DIR/cli-build/sapi/cli/php" \
#   "$SRC_DIR/apache2-build/modules" \
#   "$PHPT_PLAIN_LOG" || true
# if command -v python3 >/dev/null 2>&1 && [ -f "$REPO_DIR/tests/phpt-baseline.txt" ] && [ -f "$REPO_DIR/scripts/check_phpt_baseline.py" ]; then
#   python3 "$REPO_DIR/scripts/check_phpt_baseline.py" "$PHPT_PLAIN_LOG" "$REPO_DIR/tests/phpt-baseline.txt"
# fi

echo "==> Running isolated PHPT suite against freshly built CLI with OPcache enabled"
PHPT_LOG="$DIST_DIR/phpt-results.txt"
OPCACHE_SO="$(php-config --extension-dir)/opcache.so"
if [ ! -f "$OPCACHE_SO" ]; then
  echo "ERROR: expected OPcache module at $OPCACHE_SO before running PHPT" >&2
  exit 1
fi
PHPT_OPCACHE_SO="$OPCACHE_SO" \
PHPT_OPCACHE_PROTECT_MEMORY=1 \
"$REPO_DIR/scripts/run_phpt_tests.sh" \
  "$SRC_DIR" \
  "$SRC_DIR/cli-build/sapi/cli/php" \
  "$SRC_DIR/apache2-build/modules" \
  "$PHPT_LOG" || true
if command -v python3 >/dev/null 2>&1 && [ -f "$REPO_DIR/tests/phpt-baseline.txt" ] && [ -f "$REPO_DIR/scripts/check_phpt_baseline.py" ]; then
  python3 "$REPO_DIR/scripts/check_phpt_baseline.py" "$PHPT_LOG" "$REPO_DIR/tests/phpt-baseline.txt"
fi

echo "==> Running the targeted IMAP encoded-word regression PHPT"
IMAP_SO="$SRC_DIR/apache2-build/modules/imap.so"
IMAP_PHPT_LOG="$DIST_DIR/phpt-imap-regression-results.txt"
if [ ! -f "$IMAP_SO" ]; then
  echo "ERROR: expected IMAP module at $IMAP_SO" >&2
  exit 1
fi
(
  cd "$SRC_DIR"
  TEST_PHP_EXECUTABLE="$SRC_DIR/cli-build/sapi/cli/php" \
  TEST_PHP_ARGS="-n -d extension_dir=$SRC_DIR/apache2-build/modules -d extension=imap.so" \
  NO_INTERACTION=1 \
  REPORT_EXIT_STATUS=0 \
  SKIP_ONLINE_TESTS=1 \
  PHP_INI_SCAN_DIR="" \
  "$SRC_DIR/cli-build/sapi/cli/php" -n \
    -d extension_dir="$SRC_DIR/apache2-build/modules" \
    -d extension=imap.so \
    run-tests.php -q --show-diff \
    ext/imap/tests/imap_mime_header_decode_trailing_encoded_word.phpt
) 2>&1 | tee "$IMAP_PHPT_LOG"
if ! grep -Fq 'PASS imap_mime_header_decode does not read beyond a final encoded word' "$IMAP_PHPT_LOG"; then
  echo "ERROR: targeted IMAP regression PHPT did not pass" >&2
  exit 1
fi

echo "==> Running packaged Apache mod_php smoke test (with OPcache installed)"
if [ -x "$REPO_DIR/scripts/test_apache_mod_php.sh" ]; then
  "$REPO_DIR/scripts/test_apache_mod_php.sh" "$DIST_DIR"
fi

echo "==> Running packaged CGI, FPM, embed, and filter SAPI smoke tests (with OPcache installed)"
if [ -x "$REPO_DIR/scripts/test_php_sapis.sh" ]; then
  "$REPO_DIR/scripts/test_php_sapis.sh" "$DIST_DIR"
fi

echo "==> Wheezy build complete: $(ls -1 "$DIST_DIR"/*.deb | wc -l) .deb packages"
