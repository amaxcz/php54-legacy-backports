#!/usr/bin/env bash
# Builds Wave-1 PECL extensions (Zend OPcache, APCu, igbinary) as Debian 7
# Wheezy packages against the freshly built php5-dev from DIST_DIR, runs
# individual checks plus a combined smoke test with OPcache enabled.
set -euo pipefail

if [ "$#" -lt 3 ]; then
  echo "usage: $0 REPO_DIR TARBALLS_DIR DIST_DIR" >&2
  exit 2
fi

REPO_DIR=$(cd "$1" && pwd)
TARBALLS_DIR=$(cd "$2" && pwd)
DIST_DIR=$(cd "$3" && pwd)
BUILD_STAMP="${BUILD_STAMP:-$(date -u +%Y%m%d.%H%M)}"
WORK_ROOT="/build/php54-wheezy-pecl"

rm -rf "$WORK_ROOT"
mkdir -p "$WORK_ROOT"

echo "==> Installing freshly built php5-common, php5-cli, php5-dev for PECL builds"
dpkg -i \
  "$DIST_DIR"/php5-common_*.deb \
  "$DIST_DIR"/php5-cli_*.deb \
  "$DIST_DIR"/php5-dev_*.deb || apt-get -f install -y

EXT_DIR=$(php-config --extension-dir)
PHPAPI=$(php-config --phpapi)
echo "Using extension_dir=$EXT_DIR phpapi=$PHPAPI"

build_pecl_deb() {
  local pkg_short="$1"    # e.g. zendopcache, apcu, igbinary
  local version="$2"      # e.g. 7.0.5
  local tarball="$3"      # e.g. zendopcache-7.0.5.tgz
  local src_sub="$4"      # e.g. zendopcache-7.0.5
  local built_so="$5"     # e.g. opcache.so
  local ini_name="$6"     # e.g. zendopcache
  local ini_body="$7"     # full .ini content
  local configure_args="$8"
  local description="$9"

  local pkg_name="php5-${pkg_short}"
  local deb_ver="${version}-1+amaxcz.${BUILD_STAMP}"
  local src_dir="$WORK_ROOT/$src_sub"
  local stage="$WORK_ROOT/pkg-${pkg_short}"

  echo "==> Building $pkg_name ($deb_ver) from $tarball"
  tar -xzf "$TARBALLS_DIR/$tarball" -C "$WORK_ROOT"

  if [ -d "$REPO_DIR/patches/$pkg_short" ] && [ -f "$REPO_DIR/patches/$pkg_short/series" ]; then
    echo "    Applying patches/$pkg_short/series (zero fuzz)"
    "$REPO_DIR/scripts/apply-patch-series.sh" "$REPO_DIR/patches/$pkg_short" "$src_dir"
  fi

  # Stamp runtime extension version to match the Debian build stamp (e.g. 7.0.5.YYYYMMDD.HHMM).
  case "$pkg_short" in
    zendopcache)
      sed -i -E "s|(#define[[:space:]]+PHP_ZENDOPCACHE_VERSION[[:space:]]+\")[^\"]+(\")|\1${version}.${BUILD_STAMP}\2|" "$src_dir/ZendAccelerator.h"
      ;;
    apcu)
      sed -i -E "s|(#define[[:space:]]+PHP_APCU_VERSION[[:space:]]+\")[^\"]+(\")|\1${version}.${BUILD_STAMP}\2|" "$src_dir/php_apc.h"
      ;;
    igbinary)
      sed -i -E "s|(#define[[:space:]]+PHP_IGBINARY_VERSION[[:space:]]+\")[^\"]+(\")|\1${version}.${BUILD_STAMP}\2|" "$src_dir/src/php5/igbinary.h"
      ;;
  esac

  (
    cd "$src_dir"
    phpize
    # shellcheck disable=SC2086
    if command -v dpkg-buildflags >/dev/null 2>&1; then
      PECL_CFLAGS="$(dpkg-buildflags --get CFLAGS) -Wall -Wformat -Wformat-security"
      PECL_CPPFLAGS="$(dpkg-buildflags --get CPPFLAGS)"
      PECL_LDFLAGS="$(dpkg-buildflags --get LDFLAGS) -Wl,-z,now -Wl,-z,noexecstack"
    else
      PECL_CFLAGS="-O2 -g -Wall -Wformat -Wformat-security"
      PECL_CPPFLAGS=""
      PECL_LDFLAGS="-Wl,-z,now -Wl,-z,noexecstack"
    fi
    # Optional stricter SSP for GCC 4.7 (test separately before enabling):
    # PECL_CFLAGS="$PECL_CFLAGS -fstack-protector-all"
    CFLAGS="$PECL_CFLAGS" CPPFLAGS="$PECL_CPPFLAGS" LDFLAGS="$PECL_LDFLAGS" \
      ./configure --with-php-config=/usr/bin/php-config $configure_args
    make -j1 CFLAGS="$PECL_CFLAGS -Werror"
    if command -v readelf >/dev/null 2>&1 && [ -f "$src_dir/modules/$built_so" ]; then
      echo "==> Hardening check for $built_so"
      readelf -d "$src_dir/modules/$built_so" | grep -E 'BIND_NOW|FLAGS' || true
      readelf -lW "$src_dir/modules/$built_so" | grep -E 'GNU_RELRO|GNU_STACK' || true
    fi
  )

  rm -rf "$stage"
  mkdir -p \
    "$stage/DEBIAN" \
    "$stage${EXT_DIR}" \
    "$stage/etc/php5/mods-available"

  install -m 644 "$src_dir/modules/$built_so" "$stage${EXT_DIR}/$built_so"
  printf '%s\n' "$ini_body" > "$stage/etc/php5/mods-available/${ini_name}.ini"

  cat > "$stage/DEBIAN/control" <<EOF
Package: ${pkg_name}
Version: ${deb_ver}
Architecture: amd64
Maintainer: Aleksey Maximov <amaxcz@users.noreply.github.com>
Section: php
Priority: optional
Depends: phpapi-${PHPAPI}, php5-common, libc6 (>= 2.4)
Description: ${description}
 Rebuilt from pinned PECL ${tarball} against php54-legacy-backports.
EOF

  cat > "$stage/DEBIAN/postinst" <<EOF
#!/bin/sh
set -e
if [ "\$1" = "configure" ]; then
  if [ -f /etc/php5/conf.d/${ini_name}.ini ] && [ ! -L /etc/php5/conf.d/${ini_name}.ini ]; then
    echo "WARNING: Unmanaged /etc/php5/conf.d/${ini_name}.ini detected; remove manual PECL config to avoid duplicate loading." >&2
  fi
  if [ -x /usr/sbin/php5enmod ]; then
    /usr/sbin/php5enmod ${ini_name} || true
  fi
fi
EOF
  chmod 755 "$stage/DEBIAN/postinst"

  cat > "$stage/DEBIAN/prerm" <<EOF
#!/bin/sh
set -e
if [ "\$1" = "remove" ] && [ -x /usr/sbin/php5dismod ]; then
  /usr/sbin/php5dismod ${ini_name} || true
fi
EOF
  chmod 755 "$stage/DEBIAN/prerm"

  local out_deb="$DIST_DIR/${pkg_name}_${deb_ver}_amd64.deb"
  dpkg-deb --build "$stage" "$out_deb"
  echo "    Built $out_deb"

  # Run extension test suite when available (with OPcache enabled for non-opcache modules)
  if [ -d "$src_dir/tests" ] && [ -f "$src_dir/run-tests.php" ]; then
    echo "    Running PHPT tests for $pkg_name"
    local extra_args=""
    if [ "$pkg_short" = "zendopcache" ]; then
      extra_args="-d zend_extension=$src_dir/modules/opcache.so -d opcache.enable=1 -d opcache.enable_cli=1"
    elif [ "$pkg_short" = "apcu" ]; then
      extra_args="-d zend_extension=$EXT_DIR/opcache.so -d opcache.enable_cli=1 -d extension=$src_dir/modules/apcu.so -d apc.enable_cli=1"
    else
      extra_args="-d zend_extension=$EXT_DIR/opcache.so -d opcache.enable_cli=1 -d extension=$src_dir/modules/igbinary.so"
    fi
    (
      cd "$src_dir"
      NO_INTERACTION=1 REPORT_EXIT_STATUS=0 TEST_PHP_EXECUTABLE=/usr/bin/php \
        TEST_PHP_ARGS="-n $extra_args" \
        /usr/bin/php -n $extra_args run-tests.php -q --show-diff tests || true
    )
  fi
}

build_pecl_deb \
  "zendopcache" \
  "7.0.5" \
  "zendopcache-7.0.5.tgz" \
  "zendopcache-7.0.5" \
  "opcache.so" \
  "zendopcache" \
  "; configuration for php Zend OPcache module
; priority=20
zend_extension=opcache.so" \
  "" \
  "Zend OPcache bytecode cache for PHP 5.4"

# Install opcache first so subsequent modules are tested with OPcache enabled.
dpkg -i "$DIST_DIR"/php5-zendopcache_*.deb

build_pecl_deb \
  "igbinary" \
  "2.0.8" \
  "igbinary-2.0.8.tgz" \
  "igbinary-2.0.8" \
  "igbinary.so" \
  "igbinary" \
  "; configuration for php igbinary module
; priority=20
extension=igbinary.so" \
  "" \
  "Binary serializer extension for PHP 5.4"

build_pecl_deb \
  "apcu" \
  "4.0.11" \
  "apcu-4.0.11.tgz" \
  "apcu-4.0.11" \
  "apcu.so" \
  "apcu" \
  "; configuration for php APCu module
; priority=20
extension=apcu.so" \
  "" \
  "APC User Cache for PHP 5.4"

echo "==> Installing PECL packages and running combined OPcache + APCu + igbinary smoke test"
dpkg -i "$DIST_DIR"/php5-igbinary_*.deb "$DIST_DIR"/php5-apcu_*.deb
php -n \
  -d zend_extension="$EXT_DIR/opcache.so" \
  -d opcache.enable=1 \
  -d opcache.enable_cli=1 \
  -d extension="$EXT_DIR/igbinary.so" \
  -d extension="$EXT_DIR/apcu.so" \
  -d apc.enabled=1 \
  -d apc.enable_cli=1 \
  -d apc.serializer=igbinary \
  -r '
    $status = opcache_get_status(false);
    if (!is_array($status) || empty($status["opcache_enabled"])) {
      fwrite(STDERR, "OPcache not enabled\n"); exit(1);
    }
    $data = array("k" => "php54", "n" => array(1, 2, 3));
    $bin = igbinary_serialize($data);
    if (igbinary_unserialize($bin) !== $data) {
      fwrite(STDERR, "igbinary round-trip failed\n"); exit(1);
    }
    if (!apc_store("smoke", $data) || apc_fetch("smoke") !== $data) {
      fwrite(STDERR, "APCu+igbinary round-trip failed\n"); exit(1);
    }
    echo "PECL smoke OK: opcache=" . phpversion("Zend OPcache")
       . " apcu=" . phpversion("apcu")
       . " igbinary=" . phpversion("igbinary") . "\n";
  '

(cd "$DIST_DIR" && sha256sum ./*.deb > SHA256SUMS)
echo "==> PECL build complete: $(ls -1 "$DIST_DIR"/php5-zendopcache_*.deb "$DIST_DIR"/php5-apcu_*.deb "$DIST_DIR"/php5-igbinary_*.deb | wc -l) PECL .deb packages"
