# Isolated PHPT Testing

Earlier manual package builds hit two issues when running PHP's built-in `run-tests.php` inside `debian/rules`:

1. `debian/rules` must check `ifneq (,$(findstring nocheck,$(DEB_BUILD_OPTIONS)))` carefully (Debian 7 `deb7u30` already handles this properly, so package builds pass `DEB_BUILD_OPTIONS=nocheck` and run PHPT cleanly via `scripts/run_phpt_tests.sh`).
2. Running `run-tests.php` without `-n` loaded `/etc/php5/cli/php.ini` alongside the build tree's `extension_dir`, causing `Module already loaded` warnings and thousands of false failures.

`scripts/run_phpt_tests.sh` fixes this by:

- Creating an empty temporary `php.ini` and exporting `PHPRC` and `PHP_INI_SCAN_DIR=""`.
- Passing `-n -c <empty php.ini>` both to the runner and via `TEST_PHP_ARGS`.
- Passing `extension_dir` explicitly when testing shared modules from `apache2-build/modules`.
- Skipping extensions that require external network daemons (`imap`, `ldap`, `pgsql`, `mysql`, `snmp`, etc.) unless run in a dedicated harness.

Example usage:

```bash
./scripts/run_phpt_tests.sh \
  /path/to/php-5.4.45 \
  /path/to/php-5.4.45/cli-build/sapi/cli/php \
  /path/to/php-5.4.45/apache2-build/modules \
  /tmp/phpt-results.txt
```

## Packaged SAPI Smoke Tests

Inside the Debian 7 Wheezy chroot, `scripts/build_wheezy.sh` installs and smoke-tests every packaged PHP 5.4 SAPI:

- `php5-cli` — full isolated PHPT suite (`scripts/run_phpt_tests.sh`) gated by `scripts/check_phpt_baseline.py` on the Ubuntu runner (Wheezy ships Python 3.2).
- `libapache2-mod-php5` — Apache 2.2 sequential request and `virtual()` subrequest checks, including `php_admin_value open_basedir` preservation after a normal or early-exit subrequest (`scripts/test_apache_mod_php.sh`).
- `php5-cgi` — live CGI request plus CVE-2012-1823 `QUERY_STRING=-s` safety check (`scripts/test_php_sapis.sh`).
- `php5-fpm` — config validation, Unix-socket FastCGI request, `/status`, and `SIGHUP` reload check (`scripts/test_php_sapis.sh`).
- `libphp5-embed` & `libapache2-mod-php5filter` — package installation and `ldd` resolution checks (`scripts/test_php_sapis.sh`).

## Why ZTS + ThreadSanitizer (`clang-tsan-zts`) Is Tested

Debian 7 Wheezy packages `php5` in **non-ZTS** mode (one request per process in Apache `prefork`, CLI, CGI, and FPM). Even so, `.github/workflows/sanitizer-check.yml` builds and tests a dedicated **`clang-tsan-zts`** lane with `--enable-maintainer-zts` and `-fsanitize=thread`.

The reason is practical: thread-safety bugs exposed under ZTS/TSan — stray `static` buffers, unguarded global state, unpaired init/shutdown paths, and missing `TSRMLS_*` discipline — are the exact same class of state-management defects that also break non-ZTS deployments during Apache `graceful` restarts, `virtual()` subrequests, persistent connections, and repeated request lifecycles (and would immediately break `worker`/`event` MPMs if anyone runs threaded builds).

Testing notes for `clang-tsan-zts` on modern Ubuntu runners (Linux 6.x):

- `./configure` runs under `setarch x86_64 -R` **without** `-fsanitize=thread` in `CFLAGS`/`LDFLAGS` (otherwise legacy `conftest` binaries fail and `SIZEOF_*` probes return `0`), and passes `-pthread` plus `pthreads_working=yes ac_cv_pthreads_cflags="-pthread" ac_cv_pthreads_lib="-lpthread"`.
- `-fsanitize=thread` is applied during `make` via `EXTRA_CFLAGS` / `EXTRA_LDFLAGS`.
- PHPT execution also runs under `setarch x86_64 -R`.
