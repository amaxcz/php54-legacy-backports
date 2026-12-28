# Upload progress and security

This PHP 5.4 build deliberately disables both session upload progress and APCu RFC1867 upload progress. The implementation and INI directives remain in the source for compatibility, but the progress callbacks do not publish progress records. This is a security decision for an old runtime, not a change to ordinary file upload handling.

Recommended explicit settings:

```ini
session.upload_progress.enabled=0
apc.rfc1867=0
```

The build also enforces the disable in the callback paths. Setting either directive to `1` does not turn progress tracking back on and does not produce an error-log message. Configuration files can retain the directives without failing to load.

## Why upload progress touches security-sensitive state

PHP receives a `multipart/form-data` request and parses its fields and file parts in the SAPI before it runs the request's PHP script. Session upload progress hooks into that parser. When enabled and the expected progress field and session identifier are present, PHP initializes the session from inside the multipart callback and writes progress data to the configured session store while the upload is still arriving. The application script has not run yet, so its authentication checks and authorization logic cannot protect this callback.

The request does not need to come from an authenticated user to reach a public upload endpoint. An unauthenticated client can send multipart input and cause PHP to process progress metadata and touch server-side session state, subject to the endpoint, session configuration, and request limits. The session identifier determines which session record is involved; an existing session store shared with other application contexts makes serializer and state consistency especially important. Upload-progress records include values derived from client-supplied form and file names. PHP's [runtime configuration manual](https://www.php.net/manual/en/session.configuration.php) warns that these names are not validated and can make an existing local-file-inclusion flaw easier to exploit.

This path also runs before normal request module activation. If parsing, allocation, session initialization, serialization, or cleanup fails at this point, the failure is inside engine/SAPI lifecycle code rather than application code. On a long-lived worker, stale request-owned state or incomplete cleanup can affect later requests. Disabling progress removes this optional callback path; it does not replace the separate hardening of the multipart parser and request lifecycle.

## Related PHP security advisories

- [CVE-2026-109618](https://www.cve.org/CVERecord?id=CVE-2026-109618) concerns out-of-memory handling and partially initialized request state. The PHP advisory describes attacker-reachable failures during web requests; this is broader than upload progress alone. The project tracks its backport in [`security.csv`](../security.csv) and applies the related SAPI and multipart hardening.
- [CVE-2026-109619](https://www.cve.org/CVERecord?id=CVE-2026-109619) concerns stale request state surviving cleanup and being used by a later request in the same worker. PHP lists disabling `session.upload_progress` as a mitigation for confirmed session-related paths, while noting that it does not block every variant. See the [PHP advisory](https://github.com/php/php-src/security/advisories/GHSA-6wmf-4rv5-p3rp) and the project's [`security.csv`](../security.csv).
- [CVE-2026-115560](https://www.cve.org/CVERecord?id=CVE-2026-115560) is a separate session-serializer mismatch path involving upload progress. The reported setup writes progress data with one serializer and later reads the same session using another; exploitation also depends on session-store sharing and, for code execution, suitable application classes. PHP says upload progress has been affected since PHP 5.4.0 and recommends disabling it as a mitigation. See the [PHP informational advisory](https://www.php.net/news/2026-10-23-1/informational-advisory-session-upload-progress) and [full technical advisory](https://github.com/php/php-src/security/advisories/GHSA-658j-r8rw-q6mx).
- [CVE-2020-7062](https://www.cve.org/CVERecord?id=CVE-2020-7062) is an earlier null-pointer crash in session upload-progress cleanup after a failed upload with cleanup disabled. PHP's [bug report](https://bugs.php.net/bug.php?id=79221) and [PHP 7 changelog](https://www.php.net/ChangeLog-7.php) document the issue. This is a historical example of a bug in the feature; it is not a claim that this specific CVE affects PHP 5.4.

These advisories describe different failure paths. Disabling upload progress reduces exposure to the session-progress paths; it is not a claim that the disable alone fixes CVE-2026-109618, every variant of CVE-2026-109619, or general multipart parsing bugs. The corresponding source fixes are tracked separately in this repository.

## What this build disables

### PHP session upload progress

The session RFC1867 callback still calls any callback that was registered before it, then returns before allocating progress state, initializing a session, updating session storage, or processing cancellation state. The hard guard is unconditional, so an explicit `session.upload_progress.enabled=1` cannot re-enable the feature.

Consequences: no progress entries are written to `$_SESSION`; another request cannot poll server-side progress; and the `cancel_upload` session value cannot cancel an in-progress upload through this mechanism. Normal PHP session use elsewhere is unchanged.

### APCu RFC1867 upload progress

APCu no longer registers `apc_rfc1867_progress()` as the SAPI multipart callback. The function remains as a no-op guard for direct C callers. An explicit `apc.rfc1867=1` does not write progress records to APCu. Other APCu caching behavior is unchanged.

## What remains enabled

The shared RFC1867 multipart parser still processes ordinary form fields and file uploads. `$_FILES`, temporary upload files, and the parser's security checks continue to work. This change disables progress reporting only; fixes to multipart bounds, malformed headers, upload cleanup, and SAPI lifecycle are separate patches.

For a browser progress indicator, use browser-side `XMLHttpRequest.upload` events. PHP server-side progress records and cancellation through those records are not available in this build.
