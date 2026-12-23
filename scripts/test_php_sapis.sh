#!/usr/bin/env bash
# Installs and smoke-tests all remaining PHP 5.4 SAPI packages inside Wheezy:
#   - php5-cgi (CGI request + CVE-2012-1823 query-string safety)
#   - php5-fpm (config test, unix-socket FastCGI request, /status, SIGHUP reload)
#   - libphp5-embed & libapache2-mod-php5filter (shared library link check)
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: $0 DIST_DIR" >&2
  exit 2
fi

DIST_DIR=$(cd "$1" && pwd)

dpkg -i \
  "$DIST_DIR"/php5-common_*.deb \
  "$DIST_DIR"/php5-cgi_*.deb \
  "$DIST_DIR"/php5-fpm_*.deb \
  "$DIST_DIR"/libphp5-embed_*.deb || apt-get -f install -y --no-install-recommends

TMP_DIR=$(mktemp -d /tmp/php54-sapi-smoke.XXXXXX)
chmod 0755 "$TMP_DIR"
FPM_PID=""
cleanup() {
  if [ -n "$FPM_PID" ] && kill -0 "$FPM_PID" 2>/dev/null; then
    kill -TERM "$FPM_PID" 2>/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      kill -0 "$FPM_PID" 2>/dev/null || break
      sleep 0.2
    done
    kill -KILL "$FPM_PID" 2>/dev/null || true
  fi
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

cat > "$TMP_DIR/smoke.php" <<'EOF'
<?php
header('Content-Type: text/plain');
echo "VER=" . PHP_VERSION . " SAPI=" . php_sapi_name() . " PID=" . getmypid() . "\n";
EOF

echo "==> Smoke-testing php5-cgi"
php5-cgi -v
CGI_OUT=$(REDIRECT_STATUS=200 REQUEST_METHOD=GET SCRIPT_FILENAME="$TMP_DIR/smoke.php" QUERY_STRING="a=1" php5-cgi)
echo "CGI: $(echo "$CGI_OUT" | tr '\r\n' ' ')"
case "$CGI_OUT" in
  *"VER=5.4.45"*"SAPI=cgi-fcgi"*) ;;
  *)
    echo "Unexpected php5-cgi response: $CGI_OUT" >&2
    exit 1
    ;;
esac

# CVE-2012-1823: a leading '-' query string must never expose source code.
CGI_SEC=$(REDIRECT_STATUS=200 REQUEST_METHOD=GET SCRIPT_FILENAME="$TMP_DIR/smoke.php" QUERY_STRING="-s" php5-cgi)
if echo "$CGI_SEC" | grep -q "php_sapi_name"; then
  echo "CVE-2012-1823 regression: php5-cgi leaked source for QUERY_STRING=-s" >&2
  exit 1
fi
echo "==> php5-cgi smoke test passed"

echo "==> Smoke-testing php5-fpm"
php5-fpm -v
FPM_SOCK="$TMP_DIR/fpm.sock"
FPM_LOG="$TMP_DIR/fpm.log"
FPM_PID_FILE="$TMP_DIR/fpm.pid"
FPM_CONF="$TMP_DIR/fpm.conf"

cat > "$FPM_CONF" <<EOF
[global]
pid = $FPM_PID_FILE
error_log = $FPM_LOG
daemonize = no

[smoke]
listen = $FPM_SOCK
listen.mode = 0660
user = www-data
group = www-data
pm = static
pm.max_children = 2
pm.status_path = /status
EOF

php5-fpm -t -y "$FPM_CONF"
php5-fpm -y "$FPM_CONF" >/dev/null 2>&1 &
FPM_PID=$!

for _ in $(seq 1 25); do
  [ -S "$FPM_SOCK" ] && break
  sleep 0.2
done
if [ ! -S "$FPM_SOCK" ]; then
  cat "$FPM_LOG" >&2 || true
  echo "php5-fpm did not create socket $FPM_SOCK" >&2
  exit 1
fi

fcgi_get() {
  local script_name="$1"
  local script_file="$2"
  python - "$FPM_SOCK" "$script_name" "$script_file" <<'PY'
import socket, struct, sys

sock_path, script_name, script_file = sys.argv[1:4]
FCGI_BEGIN_REQUEST, FCGI_PARAMS, FCGI_STDIN, FCGI_STDOUT, FCGI_END_REQUEST = 1, 4, 5, 6, 3
FCGI_RESPONDER = 1

def rec(rtype, req_id, body):
    return struct.pack("!BBHHBB", 1, rtype, req_id, len(body), 0, 0) + body

def nv(k, v):
    def enc_len(n):
        return struct.pack("!B", n) if n < 128 else struct.pack("!I", n | 0x80000000)
    return enc_len(len(k)) + enc_len(len(v)) + k + v

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(10)
s.connect(sock_path)
s.sendall(rec(FCGI_BEGIN_REQUEST, 1, struct.pack("!HB5s", FCGI_RESPONDER, 0, "\x00" * 5)))
params = "".join([
    nv("REQUEST_METHOD", "GET"),
    nv("SCRIPT_NAME", script_name),
    nv("SCRIPT_FILENAME", script_file),
    nv("REQUEST_URI", script_name),
    nv("QUERY_STRING", ""),
    nv("SERVER_PROTOCOL", "HTTP/1.1"),
    nv("GATEWAY_INTERFACE", "CGI/1.1"),
    nv("CONTENT_LENGTH", "0"),
])
s.sendall(rec(FCGI_PARAMS, 1, params))
s.sendall(rec(FCGI_PARAMS, 1, ""))
s.sendall(rec(FCGI_STDIN, 1, ""))

out = []
buf = ""
while True:
    while len(buf) < 8:
        chunk = s.recv(4096)
        if not chunk:
            raise SystemExit("unexpected EOF from FastCGI")
        buf += chunk
    ver, rtype, req_id, clen, pad, _ = struct.unpack("!BBHHBB", buf[:8])
    buf = buf[8:]
    while len(buf) < clen + pad:
        chunk = s.recv(4096)
        if not chunk:
            raise SystemExit("truncated FastCGI record")
        buf += chunk
    body, buf = buf[:clen], buf[clen + pad:]
    if rtype == FCGI_STDOUT:
        out.append(body)
    elif rtype == FCGI_END_REQUEST:
        break
s.close()
sys.stdout.write("".join(out))
PY
}

FPM_OUT=$(fcgi_get "/smoke.php" "$TMP_DIR/smoke.php")
echo "FPM: $(echo "$FPM_OUT" | tr '\r\n' ' ')"
case "$FPM_OUT" in
  *"VER=5.4.45"*"SAPI=fpm-fcgi"*) ;;
  *)
    cat "$FPM_LOG" >&2 || true
    echo "Unexpected php5-fpm response: $FPM_OUT" >&2
    exit 1
    ;;
esac

FPM_STATUS=$(fcgi_get "/status" "/status")
echo "FPM /status: $(echo "$FPM_STATUS" | tr '\r\n' ' ')"
case "$FPM_STATUS" in
  *"pool:"*"smoke"*) ;;
  *)
    echo "Unexpected php5-fpm /status response: $FPM_STATUS" >&2
    exit 1
    ;;
esac

# Verify SIGHUP reload patch keeps FPM healthy and serving.
kill -HUP "$FPM_PID"
sleep 1
FPM_RELOAD=$(fcgi_get "/smoke.php" "$TMP_DIR/smoke.php")
echo "FPM post-HUP: $(echo "$FPM_RELOAD" | tr '\r\n' ' ')"
case "$FPM_RELOAD" in
  *"VER=5.4.45"*"SAPI=fpm-fcgi"*) ;;
  *)
    cat "$FPM_LOG" >&2 || true
    echo "php5-fpm failed after SIGHUP reload: $FPM_RELOAD" >&2
    exit 1
    ;;
esac

if grep -E -i 'segfault|fatal|coredump|SIGSEGV' "$FPM_LOG"; then
  echo "Unexpected fatal entries in php5-fpm log!" >&2
  exit 1
fi
echo "==> php5-fpm smoke test passed"

echo "==> Checking libphp5-embed and libapache2-mod-php5filter shared libraries"
if [ ! -f /usr/lib/php5/libphp5.so ]; then
  echo "Missing expected shared library: /usr/lib/php5/libphp5.so" >&2
  exit 1
fi
if ldd /usr/lib/php5/libphp5.so | grep -q "not found"; then
  echo "Unresolved library dependency in /usr/lib/php5/libphp5.so:" >&2
  ldd /usr/lib/php5/libphp5.so >&2
  exit 1
fi
echo "  ldd OK: /usr/lib/php5/libphp5.so"

# libapache2-mod-php5filter conflicts with libapache2-mod-php5, so swap it in
# cleanly after the mod_php smoke test has already completed.
dpkg -r php5 libapache2-mod-php5 >/dev/null 2>&1 || true
dpkg -i "$DIST_DIR"/libapache2-mod-php5filter_*.deb || apt-get -f install -y --no-install-recommends
if [ ! -f /usr/lib/apache2/modules/libphp5filter.so ]; then
  echo "Missing expected shared library: /usr/lib/apache2/modules/libphp5filter.so" >&2
  exit 1
fi
if ldd /usr/lib/apache2/modules/libphp5filter.so | grep -q "not found"; then
  echo "Unresolved library dependency in /usr/lib/apache2/modules/libphp5filter.so:" >&2
  ldd /usr/lib/apache2/modules/libphp5filter.so >&2
  exit 1
fi
echo "  ldd OK: /usr/lib/apache2/modules/libphp5filter.so"
echo "==> All PHP 5.4 SAPI smoke tests passed"
