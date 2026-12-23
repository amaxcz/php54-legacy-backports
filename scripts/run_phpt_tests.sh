#!/usr/bin/env bash
# Runs PHP 5.4's built-in run-tests.php (PHPT) in a clean environment without
# loading /etc/php5/cli/php.ini (which otherwise causes duplicate-module warnings
# and invalidates the test suite).
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "usage: $0 SOURCE_DIR PHP_CLI [EXTENSION_DIR] [LOG_FILE] [TEST_TARGETS...]" >&2
  exit 2
fi

SOURCE_DIR=$(cd "$1" && pwd)
PHP_CLI="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
shift 2

EXT_DIR=""
if [ "$#" -ge 1 ]; then
  EXT_DIR="$1"
  shift
fi

LOG_FILE="${PHPT_LOG:-/tmp/php54-phpt-results.txt}"
if [ "$#" -ge 1 ]; then
  LOG_FILE="$1"
  shift
fi

if [ ! -x "$PHP_CLI" ]; then
  echo "PHP CLI binary is not executable: $PHP_CLI" >&2
  exit 1
fi
if [ ! -f "$SOURCE_DIR/run-tests.php" ]; then
  echo "run-tests.php not found in $SOURCE_DIR" >&2
  exit 1
fi

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

# Provide a clean php.ini with an isolated session.save_path and explicit
# shared extension loading from EXT_DIR (no /etc/php5/cli/php.ini contamination).
mkdir -p "$TMP_DIR/sessions"
{
  echo "session.save_path = $TMP_DIR/sessions"
  echo "date.timezone = UTC"
  if [ -n "$EXT_DIR" ] && [ -d "$EXT_DIR" ]; then
    echo "extension_dir = $EXT_DIR"
    for so in "$EXT_DIR"/*.so; do
      [ -f "$so" ] || continue
      base=$(basename "$so")
      case "$base" in
        gd.so|curl.so|bz2.so|enchant.so|exif.so|ftp.so|gmp.so|intl.so|mcrypt.so|phar.so|pspell.so|recode.so|soap.so|sqlite3.so|tidy.so|wddx.so|xmlrpc.so|xsl.so)
          echo "extension = $base"
          ;;
      esac
    done
  fi
  if [ -n "${PHPT_OPCACHE_SO:-}" ] && [ -f "$PHPT_OPCACHE_SO" ]; then
    echo "zend_extension = $PHPT_OPCACHE_SO"
    echo "opcache.enable = 1"
    echo "opcache.enable_cli = 1"
    if [ "${PHPT_OPCACHE_PROTECT_MEMORY:-0}" = "1" ]; then
      echo "opcache.protect_memory = 1"
    fi
  fi
} > "$TMP_DIR/php.ini"

PHP_ARGS=(-n -c "$TMP_DIR/php.ini")

# Collect default test targets if none were provided.
TARGETS=("$@")
if [ "${#TARGETS[@]}" -eq 0 ]; then
  for dir in Zend tests sapi/cli/tests; do
    if [ -d "$SOURCE_DIR/$dir" ]; then
      TARGETS+=("$dir")
    fi
  done
  for ext_dir in "$SOURCE_DIR"/ext/*/tests; do
    [ -d "$ext_dir" ] || continue
    ext=$(basename "$(dirname "$ext_dir")")
    case "$ext" in
      imap|interbase|ldap|odbc|pgsql|pdo_dblib|pdo_firebird|pdo_odbc|pdo_pgsql|snmp|mysql|mysqli|pdo_mysql)
        continue
        ;;
    esac
    TARGETS+=("ext/$ext/tests")
  done
fi

echo "Running isolated PHPT suite against $PHP_CLI"
echo "Log: $LOG_FILE"
echo "Targets: ${#TARGETS[@]} directories"

set +e
(
  cd "$SOURCE_DIR"
  TEST_PHP_EXECUTABLE="$PHP_CLI" \
  TEST_PHP_ARGS="-n -c $TMP_DIR/php.ini" \
  NO_INTERACTION=1 \
  REPORT_EXIT_STATUS=0 \
  PHP_INI_SCAN_DIR="" \
  PHPRC="$TMP_DIR" \
  "$PHP_CLI" "${PHP_ARGS[@]}" run-tests.php -q --show-diff "${TARGETS[@]}"
) 2>&1 | tee "$LOG_FILE"
rc=${PIPESTATUS[0]}
set -e

echo "--- PHPT summary ---"
grep -E '^(Tests failed|Tests passed|Tests skipped|Expected fail|Warned)' "$LOG_FILE" || true
exit "$rc"
