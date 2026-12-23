# php54-legacy-backports

> **WARNING: Heavy development — not ready for production use.**
> This repository is currently being stabilized and verified in CI (starting with Debian 7 Wheezy). Do not deploy packages or APT configuration from this repository to production systems until the first verified release is published.

[Project website and APT repository](https://php54-legacy-backports.dont-stop-me-now.com/)

Security backports for **PHP 5.4.45** on **Debian 7 Wheezy** and **Ubuntu 12.04 Precise (`amd64`)**, built reproducibly from the pinned Debian 7 ELTS `5.4.45-0+deb7u30` baseline and designed to run alongside [`apache22-legacy-backports`](https://github.com/amaxcz/apache22-legacy-backports).

## Current Status

- **`php5` `5.4.45-0+deb7u30+amaxcz.*`** — Debian 7 Wheezy (`wheezy`) and Ubuntu 12.04 Precise (`precise`) builds using the default system OpenSSL (`--with-openssl=/usr`).
- **Zero-fuzz patch series** — `patches/php5/` contains **142 patches** layered cleanly on top of the 186 stock Debian 7 ELTS patches (`upstream-tarballs.sha` → `patched-source.sha`).
- **Isolated PHPT test runner** — `scripts/run_phpt_tests.sh` runs PHP's built-in `run-tests.php` with `-n` and an empty `PHPRC` so system `/etc/php5/cli/php.ini` modules never collide with build-tree modules.
- **APT & VEX Security Portal** — multi-suite signed APT repository (`wheezy` + `precise`) with monthly `Valid-Until` refresh and [`security.csv`](security.csv) published via `gh-pages`.

## Security Coverage (`php2shell` and More)

This build includes backports protecting against the **`php2shell`** vulnerability family on PHP 5.4 (Debian 7 Wheezy and Ubuntu 12.04 Precise):

- `CVE-2026-109618` / `CVE-2026-109619` (`session.upload_progress` & `unserialize`)
- `CVE-2026-126714`, `CVE-2026-128064`, `CVE-2026-128988`, `CVE-2026-129496`
- `CVE-2026-129289` (via `FPM-incomplete-stdin-record.patch` + `security-review-followups.patch`)
- `CVE-2026-151113` / `CVE-2026-150630` (Apache lifecycle)
- `GHSA-588p-2r25-9crr` (`mysqlnd`) and `GHSA-8mvj-9vcm-2r68` (`ps_files_path_create()` defense-in-depth)

…and many other security fixes across PHP 5.4 core and Wave-1 PECL extensions (`Zend OPcache`, `APCu`, `igbinary`), including static-analysis, UBSan, ASan, TSan, and Valgrind findings. See [`security.csv`](security.csv) for the full tracked list.

## Scope and System Libraries

- Builds currently link against **default system OpenSSL** (`--with-openssl=/usr`) and distribution runtime libraries (`libpcre3`, `zlib1g`, `libxml2`, `libmysqlclient18`, etc.). Static dependency bundling is intentionally out of scope for this cycle.
- `php5-mysql` delegates SQL escaping to the system `libmysqlclient18` library rather than `mysqlnd`.
- PECL extensions (such as `Zend OPcache`) are packaged outside this repository.

## APT Repository, Installation, and Upgrade

APT `0.8`/`0.9` on Debian 7 Wheezy and Ubuntu 12.04 Precise does not support `signed-by=` or modern TLS 1.2+ endpoints out of the box. Download the archive keyring over plain HTTP, verify its pinned SHA-256 checksum, and rely on the RSA-4096 `Release` signature:

- **OpenPGP Fingerprint:** `8DDA A69F DE6C 2B8A 76D1 EEBC 6C97 03C9 87E8 BE47`
- **SHA-256 (`key.gpg`):** `f48f48984ec7baafb4ca0156c9fe9f9b800e7ede809ec72acb6d19d3e33ebd02`
- **SHA-256 (`key.asc`):** `d7f3f0da42ddedc9c8b162523a2f893e838877f5a7d138b191c867c39dee47a5`

<details open>
<summary>Debian 7 Wheezy (<code>wheezy</code>)</summary>

```bash
(
  KEY_SHA256="f48f48984ec7baafb4ca0156c9fe9f9b800e7ede809ec72acb6d19d3e33ebd02"
  KEY_PATH="/etc/apt/trusted.gpg.d/dont-stop-me-now-archive-keyring.gpg"
  [ -r "$KEY_PATH" ] && echo "$KEY_SHA256  $KEY_PATH" | sha256sum -c - >/dev/null 2>&1 || {
    TEMP_KEYRING=$(mktemp) && \
    wget -qO "$TEMP_KEYRING" http://php54-legacy-backports.dont-stop-me-now.com/key.gpg && \
    echo "$KEY_SHA256  $TEMP_KEYRING" | sha256sum -c - && \
    install -m 0644 "$TEMP_KEYRING" "$KEY_PATH"
    rc=$?; rm -f "$TEMP_KEYRING"; [ "$rc" -eq 0 ]
  }
) && \
echo "deb http://php54-legacy-backports.dont-stop-me-now.com wheezy main" \
  > /etc/apt/sources.list.d/php54-legacy-backports.list && \
apt-get update && \
apt-get upgrade
```

</details>

<details>
<summary>Ubuntu 12.04 Precise (<code>precise</code>)</summary>

```bash
(
  KEY_SHA256="f48f48984ec7baafb4ca0156c9fe9f9b800e7ede809ec72acb6d19d3e33ebd02"
  KEY_PATH="/etc/apt/trusted.gpg.d/dont-stop-me-now-archive-keyring.gpg"
  [ -r "$KEY_PATH" ] && echo "$KEY_SHA256  $KEY_PATH" | sha256sum -c - >/dev/null 2>&1 || {
    TEMP_KEYRING=$(mktemp) && \
    wget -qO "$TEMP_KEYRING" http://php54-legacy-backports.dont-stop-me-now.com/key.gpg && \
    echo "$KEY_SHA256  $TEMP_KEYRING" | sha256sum -c - && \
    install -m 0644 "$TEMP_KEYRING" "$KEY_PATH"
    rc=$?; rm -f "$TEMP_KEYRING"; [ "$rc" -eq 0 ]
  }
) && \
echo "deb http://php54-legacy-backports.dont-stop-me-now.com precise main" \
  > /etc/apt/sources.list.d/php54-legacy-backports.list && \
apt-get update && \
apt-get upgrade
```

</details>

## Testing and Verification

- **PHPT test suite:** `scripts/run_phpt_tests.sh` runs PHP's built-in `run-tests.php` cleanly without host `php.ini` interference. See [docs/phpt-testing.md](docs/phpt-testing.md).
- **Apache 2.2 integration:** `scripts/test_apache_mod_php.sh` installs `libapache2-mod-php5` and verifies `apache2ctl -t`, keep-alive requests, `virtual()` subrequests, and clean error logs.
- **Consistency checks:** `scripts/lint_vex.py` validates `security.csv`, `patches/php5/series`, pinned SHAs, and README patch counts.
- **Sanitizers:** `.github/workflows/sanitizer-check.yml` builds PHP 5.4 CLI with ASan/UBSan in CI and runs targeted PHPT suites.
