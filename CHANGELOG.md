# Changelog

This file records notable security, compatibility, build, and test changes in `php54-legacy-backports`.

## Unreleased

### Security

- Disabled PHP session upload progress and APCu RFC1867 upload progress in their callback paths. Their INI directives remain recognized for existing configurations, but setting them to `1` does not enable progress tracking. Ordinary multipart parsing and `$_FILES` uploads remain available.

### Documentation

- Documented the pre-script session upload-progress path, its server-side state, related PHP security advisories, and the limits of disabling progress.

## 2026-12-27

### Security fixes

- Backported fixes for unsafe request and worker state, including CVE-2026-109618, CVE-2026-109619, CVE-2026-129289, CVE-2026-129496, CVE-2026-151113, and CVE-2026-150630.
- Hardened multipart processing, upload cleanup, and failure handling. Added bounds and state checks for malformed parts and retained the session extension API while guarding upload-progress configuration changes.
- Fixed `open_basedir` restoration after an Apache `virtual()` subrequest, including an early-exit path where the child request had `engine` disabled.
- Corrected defects across SOAP, Phar, DOM, streams, MySQL drivers, FPM/FastCGI, and core serialization paths, including lifetime, bounds, and error-cleanup issues.
- Fixed memory, reference-count, serializer, and shared-memory handling in APCu, Zend OPcache, and igbinary.

### Build and regression coverage

- Added Apache `mod_php` regression coverage for repeated requests, `virtual()` subrequests, and preservation of `open_basedir` after an early child-request exit.
- Made the FTP test server request an OS-assigned port and handle transient bind conflicts instead of failing on a fixed busy port.
- Corrected PHP 5.4 test-runner and Valgrind invocation issues, and tightened assertions that the intended suites actually ran.
- Removed the unsupported Ubuntu 12.04 Precise build target; Debian 7 Wheezy remains the supported build target.

## 2026-12-26

### Wheezy compiler and build fixes

- Fixed compiler warnings and portability issues exposed by the Debian 7 GCC toolchain across core and extensions.
- Corrected 64-bit PDO and Firebird handling, pointer and prototype mismatches, and related extension build issues.
- Updated PHPT expectations for behavior intentionally changed by security fixes and corrected test patch context.
- Fixed the OPcache extension loading path in the Wheezy build and installed the Apache prefork module in the build environment for `mod_php` coverage.

## 2026-12-23

### Project setup

- Established the public repository layout and patch series for PHP 5.4.45 and the bundled PECL extensions.
- Added zero-fuzz source replay, patch and security-metadata consistency checks, isolated PHPT execution, Debian 7 build workflows, sanitizer workflows, signed APT repository generation, and GitHub release publishing.
