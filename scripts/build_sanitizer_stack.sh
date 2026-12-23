#!/usr/bin/env bash
# Reproducibly unpacks PHP 5.4.45 + Debian ELTS + php54-legacy-backports +
# packaging/wheezy patches (zero-drift replay from main), builds PHP CLI
# (and embed SAPI when BUILD_EMBED=1) using the same COMMON_CONFIG & shared
# extension split as dpkg-buildpackage, plus Wave-1 PECL modules (Zend OPcache,
# APCu, igbinary) under the active compiler and sanitizer flags.
set -euo pipefail

if [ "$#" -lt 3 ]; then
  echo "usage: $0 REPO_DIR TARBALLS_DIR BUILD_DIR" >&2
  exit 2
fi

REPO_DIR=$(cd "$1" && pwd)
TARBALLS_DIR=$(cd "$2" && pwd)
BUILD_DIR=$(mkdir -p "$3" && cd "$3" && pwd)

SRC_DIR="$BUILD_DIR/php-5.4.45"
PREFIX="$BUILD_DIR/prefix"
PECL_DIR="$BUILD_DIR/pecl"
MOD_DIR="$BUILD_DIR/modules"

CC_BIN="${CC:-gcc}"
CXX_BIN="${CXX:-}"
if [ -z "$CXX_BIN" ]; then
  case "$CC_BIN" in
    clang*) CXX_BIN="clang++" ;;
    *) CXX_BIN="g++" ;;
  esac
fi
OPT_FLAG="${OPT_FLAG:--O1}"
SAN_FLAGS="${SAN_FLAGS:-}"
EXTRA_CONFIGURE="${EXTRA_CONFIGURE:-}"
BUILD_EMBED="${BUILD_EMBED:-0}"
EXTRA_MAKE_ARGS="${EXTRA_MAKE_ARGS:-}"
OPENSSL_DIR="${OPENSSL_DIR:-/usr}"
OPENSSL_RPATH=""
if [ "$OPENSSL_DIR" != "/usr" ]; then
  OPENSSL_RPATH="-Wl,-rpath,$OPENSSL_DIR/lib/x86_64-linux-gnu -Wl,-rpath,$OPENSSL_DIR/lib"
fi

COMMON_CFLAGS="-std=gnu89 -fcommon -fno-omit-frame-pointer -Wall -Wformat -Wformat-security -Wno-error -DATTRIBUTE_UNUSED= -include stdint.h -DHAVE_POSIX_READDIR_R=1 -DU_DEFINE_FALSE_AND_TRUE=1 -D_GNU_SOURCE -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64"
COMMON_CXXFLAGS="-fpermissive -fno-omit-frame-pointer -Wno-error -Wno-deprecated-declarations -DU_DEFINE_FALSE_AND_TRUE=1 -D_GNU_SOURCE"

rm -rf "$SRC_DIR" "$PREFIX" "$PECL_DIR" "$MOD_DIR"
mkdir -p "$PREFIX" "$PECL_DIR" "$MOD_DIR"

echo "==> Verifying upstream tarball checksums"
(cd "$TARBALLS_DIR" && sha256sum -c SHA256SUMS)

echo "==> Unpacking PHP 5.4.45 + Debian ELTS + php54-legacy-backports (zero fuzz)"
tar -xzf "$TARBALLS_DIR/php5_5.4.45.orig.tar.gz" -C "$BUILD_DIR"
tar -xzf "$TARBALLS_DIR/php5_5.4.45-0+deb7u30.debian.tar.gz" -C "$SRC_DIR"
"$REPO_DIR/scripts/apply-patch-series.sh" "$SRC_DIR/debian/patches" "$SRC_DIR"
"$REPO_DIR/scripts/apply-patch-series.sh" "$REPO_DIR/patches/php5" "$SRC_DIR"
for p in "$REPO_DIR"/packaging/wheezy/*.patch; do
  [ -f "$p" ] || continue
  echo "Applying $(basename "$p")"
  patch --batch --forward --fuzz=0 -p1 -d "$SRC_DIR" < "$p"
done
# Remove stale bundled 2003 zlib headers (ext/zlib/zconf.h has #warning and
# defines z_off_t as long instead of off_t); PHP links against system libz.
rm -f "$SRC_DIR/ext/zlib/zlib.h" "$SRC_DIR/ext/zlib/zconf.h"

# Mirrors debian/rules COMMON_CONFIG + shared extension split (including
# exif, ftp, phar, soap, wddx as =shared per packaging/wheezy/01-*).
DEB_CONFIGURE=(
  --sysconfdir=/etc
  --localstatedir=/var
  --with-libdir=lib/x86_64-linux-gnu
  --disable-debug
  --with-regex=php
  --disable-rpath
  --with-pic
  --with-layout=GNU
  --enable-calendar
  --enable-sysvsem
  --enable-sysvshm
  --enable-sysvmsg
  --enable-bcmath
  --with-bz2
  --enable-ctype
  --with-iconv
  --enable-exif=shared
  --enable-ftp=shared
  --with-gettext
  --enable-mbstring
  --with-pcre-regex=/usr
  --enable-shmop
  --enable-sockets
  --enable-wddx=shared
  --with-libxml-dir=/usr
  --with-zlib
  --with-openssl="$OPENSSL_DIR"
  --enable-phar=shared
  --enable-soap=shared
  --enable-zip
  --with-mhash=yes
  --with-mysql-sock=/var/run/mysqld/mysqld.sock
  --enable-pcntl
  --without-mm
  --with-curl=shared,/usr
  --with-zlib-dir=/usr
  --with-gd=shared
  --enable-gd-native-ttf
  --with-gmp=shared,/usr
  --with-jpeg-dir=shared,/usr
  --with-png-dir=shared,/usr
  --with-freetype-dir=shared,/usr
  --without-t1lib
  --disable-intl
  --with-sqlite3=shared,/usr
  --with-tidy=shared,/usr
  --with-xsl=shared,/usr
  --with-xmlrpc=shared
  --enable-pdo=shared
  --with-pdo-sqlite=shared,/usr
  --enable-mysqlnd=shared
  --with-mysql=shared,mysqlnd
  --with-mysqli=shared,mysqlnd
  --with-pdo-mysql=shared,mysqlnd
)

if [ "$BUILD_EMBED" = "1" ]; then
  DEB_CONFIGURE+=(--enable-embed=static)
fi

echo "==> Configuring and building PHP 5.4.45 (CC=$CC_BIN CXX=$CXX_BIN OPT=$OPT_FLAG SAN='$SAN_FLAGS')"
# ASan/TSan are incompatible with RTLD_DEEPBIND on dlopen() (google/sanitizers#611).
sed -i 's/| RTLD_DEEPBIND//g' "$SRC_DIR/Zend/zend.h"
(
  cd "$SRC_DIR"
  export ASAN_OPTIONS="detect_leaks=0:halt_on_error=0:symbolize=1"
  export UBSAN_OPTIONS="print_stacktrace=0:halt_on_error=0"
  export TSAN_OPTIONS="halt_on_error=0"
  export CC="$CC_BIN"
  export CXX="$CXX_BIN"
  if [ -n "$EXTRA_MAKE_ARGS" ]; then
    export CFLAGS="${OPT_FLAG} -g ${COMMON_CFLAGS} -pthread"
    export CXXFLAGS="${OPT_FLAG} -g ${COMMON_CXXFLAGS} -pthread"
    export LDFLAGS="-pthread ${OPENSSL_RPATH}"
    export pthreads_working=yes
    export ac_cv_pthreads_cflags="-pthread"
    export ac_cv_pthreads_lib="pthread"
    # shellcheck disable=SC2086
    echo "==> [php5-core] configure (ZTS)"
    setarch x86_64 -R ./configure --prefix="$PREFIX" "${DEB_CONFIGURE[@]}" $EXTRA_CONFIGURE
    # shellcheck disable=SC2086
    echo "==> [php5-core] make -j$(nproc) (ZTS)"
    make -j"$(nproc)" $EXTRA_MAKE_ARGS
  else
    export CFLAGS="${OPT_FLAG} -g ${COMMON_CFLAGS} ${SAN_FLAGS}"
    export CXXFLAGS="${OPT_FLAG} -g ${COMMON_CXXFLAGS} ${SAN_FLAGS}"
    export LDFLAGS="${SAN_FLAGS} ${OPENSSL_RPATH}"
    # shellcheck disable=SC2086
    echo "==> [php5-core] configure"
    ./configure --prefix="$PREFIX" "${DEB_CONFIGURE[@]}" $EXTRA_CONFIGURE
    echo "==> [php5-core] make -j$(nproc)"
    make -j"$(nproc)"
  fi
  echo "==> [php5-core] make install"
  make install
)

# Stage all built shared PHP extensions (exif.so, ftp.so, phar.so, soap.so, wddx.so, etc.)
cp -f "$SRC_DIR"/modules/*.so "$MOD_DIR"/ 2>/dev/null || true

PHP_CONFIG="$PREFIX/bin/php-config"
PHPIZE="$PREFIX/bin/phpize"
export PATH="$PREFIX/bin:$PATH"

build_pecl_ext() {
  local name="$1"
  local tarball="$2"
  local sub="$3"
  local so_name="$4"
  local extra_cfg="$5"
  local dir="$PECL_DIR/$sub"

  echo "==> Building PECL $name ($tarball)"
  tar -xzf "$TARBALLS_DIR/$tarball" -C "$PECL_DIR"
  if [ -f "$REPO_DIR/patches/$name/series" ]; then
    "$REPO_DIR/scripts/apply-patch-series.sh" "$REPO_DIR/patches/$name" "$dir"
  fi
  (
    cd "$dir"
    "$PHPIZE" || true
    if [ ! -x ./configure ] || grep -q 'AC_PROG_LIBTOOL' ./configure 2>/dev/null; then
      for m4 in /usr/share/aclocal/libtool.m4 /usr/share/aclocal/ltoptions.m4 /usr/share/aclocal/ltsugar.m4 /usr/share/aclocal/ltversion.m4 /usr/share/aclocal/lt~obsolete.m4; do
        [ -f "$m4" ] && cat "$m4" >> aclocal.m4
      done
      autoconf -f
      autoheader -f
    fi
    export CC="$CC_BIN"
    if [ -n "$EXTRA_MAKE_ARGS" ]; then
      export CFLAGS="${OPT_FLAG} -g ${COMMON_CFLAGS} -pthread"
      export LDFLAGS="-pthread ${OPENSSL_RPATH}"
      # shellcheck disable=SC2086
      echo "==> [pecl-$name] configure (ZTS)"
      setarch x86_64 -R ./configure --with-php-config="$PHP_CONFIG" $extra_cfg
      cp -f "$SRC_DIR/libtool" ./libtool
      # shellcheck disable=SC2086
      echo "==> [pecl-$name] make -j$(nproc) (ZTS)"
      make -j"$(nproc)" LIBTOOL="/bin/bash $SRC_DIR/libtool --tag=CC" $EXTRA_MAKE_ARGS
    else
      export CFLAGS="${OPT_FLAG} -g ${COMMON_CFLAGS} ${SAN_FLAGS}"
      export LDFLAGS="${SAN_FLAGS} ${OPENSSL_RPATH}"
      # shellcheck disable=SC2086
      echo "==> [pecl-$name] configure"
      ./configure --with-php-config="$PHP_CONFIG" $extra_cfg
      cp -f "$SRC_DIR/libtool" ./libtool
      echo "==> [pecl-$name] make -j$(nproc)"
      make -j"$(nproc)" LIBTOOL="/bin/bash $SRC_DIR/libtool --tag=CC"
    fi
  )
  cp -f "$dir/modules/$so_name" "$MOD_DIR/$so_name"
}

build_pecl_ext zendopcache zendopcache-7.0.5.tgz zendopcache-7.0.5 opcache.so "--enable-opcache"
build_pecl_ext apcu apcu-4.0.11.tgz apcu-4.0.11 apcu.so ""
build_pecl_ext igbinary igbinary-2.0.8.tgz igbinary-2.0.8 igbinary.so ""

echo "==> Sanitizer build complete: PHP=$($PREFIX/bin/php -v | head -n1)"
ls -lh "$MOD_DIR"
