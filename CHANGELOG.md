# Changelog

All notable changes to `php54-legacy-backports` are recorded in this file.

## Unreleased

- Hard-disable PHP session and APCu RFC1867 upload progress while retaining their INI directives for configuration compatibility. Ordinary multipart upload handling is unchanged.
- Initial public repository layout matching `apache22-legacy-backports`:
  - Separate `upstream-tarballs`, `patched-source`, `main`, and `gh-pages` branches.
  - Zero-fuzz replay of all Debian 7 ELTS (`deb7u30`) patches plus all backports in `patches/php5/series` (malformed hunk headers in `0038-zlib-largefile-function-renaming.patch`, `CVE-2026-151113_CVE-2026-150630-apache-lifecycle.patch`, and `GH-25329-string-offset-error-handler-lifetime.patch` corrected).
  - Fixed `DEB_BUILD_OPTIONS=nocheck` substring bug in `packaging/wheezy/debian-rules-nocheck.patch`.
  - Isolated `run_phpt_tests.sh` runner that avoids `/etc/php5/cli/php.ini` double-loading contamination.
  - Multi-target Debian 7 Wheezy and Ubuntu 12.04 Precise `debootstrap` build workflows, sanitizer workflow, consistency lint, signed APT repository (`apt_repo.py`), and GitHub Releases publishing.
