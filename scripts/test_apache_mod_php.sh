#!/usr/bin/env bash
# Installs the core PHP 5.4 packages alongside Apache 2.2 inside the chroot and
# runs basic ABI, CLI, sequential mod_php request, and virtual() subrequest smoke tests.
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

TMP_HTML=$(mktemp -d /var/www/php54-smoke.XXXXXX)
chmod 0755 "$TMP_HTML"
APACHE_CONF=/etc/apache2/conf.d/php54-openbasedir-smoke.conf
trap 'rm -f "$APACHE_CONF"; rm -rf "$TMP_HTML"; service apache2 stop >/dev/null 2>&1 || true' EXIT

cat > "$APACHE_CONF" <<EOF
<Directory "$TMP_HTML">
    php_admin_value open_basedir "$TMP_HTML"
</Directory>
<Directory "$TMP_HTML/engine-off">
    php_admin_flag engine off
</Directory>
EOF

mkdir -p "$TMP_HTML/engine-off"
chmod 0755 "$TMP_HTML/engine-off"
apache2ctl -t

cat > "$TMP_HTML/sub.php" <<'EOF'
<?php echo "SUB:" . getmypid(); ?>
EOF

cat > "$TMP_HTML/index.php" <<'EOF'
<?php
header('Content-Type: text/plain');
$case = isset($_GET['case']) ? $_GET['case'] : 'normal';
$target = '/__PHP54_SMOKE_DIR__/sub.php';
if ($case === 'early') {
	$target = '/__PHP54_SMOKE_DIR__/engine-off/sub.php';
}
$expected = realpath(__DIR__);
$before = ini_get('open_basedir');
@virtual($target);
$after = ini_get('open_basedir');
$outside = @file_get_contents('/etc/hosts');
$restricted_before = strpos($before, $expected) !== false;
$restricted_after = strpos($after, $expected) !== false;
if (!$restricted_before || !$restricted_after || $outside !== false) {
	echo "OPEN_BASEDIR_REGRESSION case=$case before=$before after=$after outside=" . ($outside === false ? 'blocked' : 'readable') . "\n";
	exit;
}
echo "OPEN_BASEDIR_OK case=$case SAPI=" . php_sapi_name() . " PID=" . getmypid() . " before=$before after=$after outside=blocked\n";
EOF

sed -i "s|__PHP54_SMOKE_DIR__|$(basename "$TMP_HTML")|" "$TMP_HTML/index.php"
cat > "$TMP_HTML/engine-off/sub.php" <<'EOF'
<?php echo "EARLY_ENGINE_OFF"; ?>
EOF

ERROR_LOG="/var/log/apache2/error.log"
BEFORE_LINES=0
if [ -f "$ERROR_LOG" ]; then
  BEFORE_LINES=$(wc -l < "$ERROR_LOG")
fi

service apache2 start
URL="http://127.0.0.1/$(basename "$TMP_HTML")/index.php"
for i in 1 2 3 4 5 6 7 8 9 10; do
  CASE=normal
  if [ $((i % 2)) -eq 0 ]; then
    CASE=early
  fi
  BODY=$(python - "$URL" "$CASE" <<'PY'
import sys, urllib2
url = sys.argv[1] + '?case=' + sys.argv[2]
resp = urllib2.urlopen(url, timeout=10)
print(resp.read().strip())
PY
  )
  echo "REQ $i ($CASE): $BODY"
  echo "$BODY" | grep -q "OPEN_BASEDIR_OK case=$CASE" || {
    echo "Unexpected open_basedir smoke response: $BODY" >&2
    exit 1
  }
  if [ "$CASE" = normal ]; then
    echo "$BODY" | grep -q 'SUB:' || {
      echo "virtual() did not execute subrequest: $BODY" >&2
      exit 1
    }
  else
    echo "$BODY" | grep -q 'EARLY_ENGINE_OFF' || {
      echo "engine-off subrequest did not take the early handler path: $BODY" >&2
      exit 1
    }
  fi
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
