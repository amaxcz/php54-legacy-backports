# Changelog

This file records notable security, compatibility, build, and test changes in `php54-legacy-backports`.

## Unreleased

### Security

- Hardened bundled GD and image-header parsing against truncated JPEG/JPEG 2000 data, invalid TIFF dimensions, signed SWF coordinates, malformed IFF/WBMP input, out-of-range PNG palette indices, and unchecked FreeType/quantizer allocation failures.
- Stop ICU grapheme helpers when break-iterator creation or text setup fails, releasing partial state before returning an error.

### Build and regression coverage

- Added focused image metadata and GD PHPT cases for malformed headers, palette indices, WBMP input, and bounded XBM lines. The tests are in the patch series; CI/runtime results are pending.
- Add an empty-magic-directory regression test for fileinfo's qsort guards.


## 2026-12-29

### Build and tests

- Fixed Wheezy GCC signed-pointer warnings in stream buffer growth and initialized user-stream callback results across bailout paths.
- Made the `posix_kill()` parameter test independent of whether process group 999 exists on the CI host.
- Added fileinfo regression coverage for loading an empty magic directory.
- Removed the obsolete IMAP header subject pointer as part of the bounded subject formatting fix.
- Refreshed the pinned `patched-source` snapshot from the current zero-fuzz replay.
- Normalized Git `ident` expansions when comparing the patched-source snapshot with replayed source.

### Security

- Reject IV-requiring ciphers in PHP 5.4 `openssl_seal()`, which has no way to return the IV required by OpenSSL; added regression coverage for rejection and no-IV cipher round trips.
- Guarded mysqlnd prepared-result cleanup from dereferencing an absent statement while recording a row-read error during result draining.
- Made `zend_llist_remove_tail()` return no value after freeing the list node, eliminating its dangling result pointer.
- Hardened malformed-input and error paths across Phar, GD, EXIF, MySQL clients, WDDX, SPL, SOAP, SQLite, PDO, OpenSSL, ZIP, and ISAPI; corrected signed length handling and callback cleanup.
- Fixed extended-DES initialization, SysV semaphore error handling, Apache and Continuity startup failures, XML-RPC base64 allocation handling, and Caudium/thttpd SAPI thread context and worker retirement.
- Fixed CGI path validation, FPM event and timer lifetimes, multipart part counting, stream filter and mmap bounds, IMAP header formatting, and LiteSpeed request boundaries. Hardened fragmented CLI-server parsing, callback bailout cleanup, CGI status line truncation, HTTP_PROXY lookup, and legacy SAPI edge cases.
- Disabled PHP session upload progress and APCu RFC1867 upload progress in their callback paths. Their INI directives remain recognized for existing configurations, but setting them to `1` does not enable progress tracking. Ordinary multipart parsing and `$_FILES` uploads remain available.
- Hardened APCu shared-memory resource handling, recursive binary dumps, reader-held cache entries, lock fallback, mmap cleanup, allocation arithmetic, and signal lifecycle. Invalid binary-load lengths and empty cache keys are rejected consistently.
- Guarded igbinary object construction and reference cleanup, and corrected OPcache persistence of empty hash tables plus boolean results from constant jump optimization.
- Fixed the cURL password callback result zval and made successful password callbacks return the complete copied password length.
- Guarded Phar's no-linked-OpenSSL signature callback against a missing result after exceptions and stopped reading the boolean result after freeing its zval.
- Bounded serialized object-length parsing and reject truncated headers before pointer advancement.
- Reject overflowing decimal repetition counts in `pack()` and `unpack()` before they reach int-sized sizing and indexing logic.
- Serialized ZTS access to legacy host resolver results before copying them into PHP-managed values.
- Stopped PDO grouped fetch processing when a `PDO::FETCH_FUNC` callback throws without producing a result, preserving the pending exception instead of passing a NULL zval to array insertion.
- Bounds-checked every read, count, and cross-reference in the SOAP disk WSDL cache parser; malformed entries are discarded and the WSDL is loaded from its source.
- Prevented signed overflow in `zend_strtod()` when parsing overlong decimal exponents; Clang UBSan exposed the overflow in the existing Phar PHPT suite.
- Rejected SOAP HTTP responses whose first header line is empty before the client searches the missing header buffer for cookies.
- Avoided null zero-length prefix copies in nested `http_build_query()` calls and skipped `qsort()` when fileinfo entry arrays are empty or singular.
- Skipped file timestamp restoration for fileinfo streams that have no pathname.
- Avoided reading fileinfo stat fields when its stat operation did not populate them.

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
