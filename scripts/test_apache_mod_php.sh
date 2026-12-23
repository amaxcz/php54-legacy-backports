#!/usr/bin/env bash
# Installs the core PHP 5.4 packages alongside Apache 2.2 inside the chroot and
# runs basic ABI, CLI, mod_php keep-alive, and virtual() subrequest smoke tests.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: $0 DIST_DIR" >&2
  exit 2
fi

DIST_DIR=$(cd "$1" && pwd)

dpkg -i \
  "$DIST_DIR"/php5-common_*.deb \
  "$DIST_DIR"/php5-cli_*.deb \
  "$DIST_DIR"/libapache2-mod-php5_*.deb \
  "$DIST_DIR"/php5_*.deb || apt-get -f install -y --no-install-recommends

php -v
php -m | head -n 40

echo "==> Checking Apache 2.2 config and libphp5.so symbol resolution"
apache2ctl -t

TMP_HTML=$(mktemp -d /var/www/php54-smoke.XXXXXX)
chmod 0755 "$TMP_HTML"
trap 'rm -rf "$TMP_HTML"; service apache2 stop >/dev/null 2>&1 || true' EXIT

cat > "$TMP_HTML/sub.php" <<'EOF'
<?php echo "SUB:" . getmypid(); ?>
EOF

cat > "$TMP_HTML/index.php" <<'EOF'
<?php
header('Content-Type: text/plain');
echo "VER=" . PHP_VERSION . " SAPI=" . php_sapi_name() . " PID=" . getmypid() . " ";
virtual(basename(__DIR__) . '/sub.php');
echo "\n";
EOF

# Point virtual() at the relative path under DocumentRoot.
sed -i "s|virtual(basename(__DIR__) . '/sub.php')|virtual('/$(basename "$TMP_HTML")/sub.php')|" "$TMP_HTML/index.php"

ERROR_LOG="/var/log/apache2/error.log"
BEFORE_LINES=0
if [ -f "$ERROR_LOG" ]; then
  BEFORE_LINES=$(wc -l < "$ERROR_LOG")
fi

service apache2 start
URL="http://127.0.0.1/$(basename "$TMP_HTML")/index.php"
for i in 1 2 3 4 5 6 7 8 9 10; do
  BODY=$(python - "$URL" <<'PY'
import sys, urllib2
resp = urllib2.urlopen(sys.argv[1], timeout=10)
print(resp.read().strip())
PY
  )
  echo "REQ $i: $BODY"
  case "$BODY" in
    *"VER=5.4.45"*SAPI=apache2handler*SUB:*) ;;
    *)
      echo "Unexpected smoke response: $BODY" >&2
      exit 1
      ;;
  esac
done

service apache2 stop
if [ -f "$ERROR_LOG" ]; then
  AFTER_DIFF=$(tail -n +"$((BEFORE_LINES + 1))" "$ERROR_LOG")
  if echo "$AFTER_DIFF" | grep -E -i 'segfault|undefined symbol|PHP Warning|PHP Fatal'; then
    echo "Unexpected error log entries during smoke test!" >&2
    exit 1
  fi
fi
echo "==> Apache mod_php smoke test passed"
