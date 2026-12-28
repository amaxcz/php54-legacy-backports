/*
 * Multi-threaded ZTS stress harness for ThreadSanitizer (TSan) verification of
 * PHP 5.4 + Zend OPcache + APCu + igbinary under concurrent requests.
 */
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "sapi/embed/php_embed.h"

typedef struct {
    int tid;
    int iterations;
    const char *script_dir;
    int failures;
} worker_arg_t;

static void *worker_main(void *arg) {
    worker_arg_t *w = (worker_arg_t *)arg;
    char code[2048];
    int i;
    TSRMLS_FETCH();

    for (i = 0; i < w->iterations; i++) {
        if (php_request_startup(TSRMLS_C) == FAILURE) {
            w->failures++;
            continue;
        }
        snprintf(code, sizeof(code),
            "$f = '%s/t_%d.php';"
            "if ($i === 0 || ($i %% 5) === 0) {"
            "  file_put_contents($f, '<?php function f_%d($x){ return $x + 1; } return f_%d(' . %d . ');');"
            "}"
            "$r = include $f;"
            "if (($i %% 7) === 0 && function_exists('opcache_invalidate')) { opcache_invalidate($f, true); }"
            "if (($i %% 11) === 0 && function_exists('opcache_get_status')) { opcache_get_status(false); }"
            /* A long value widens the window where getenv() copies a pointer
             * that another request is unsetting during request shutdown. */
            "$expected = str_repeat(chr(65 + %d), 65536) . (%d * 100000 + %d);"
            "if (!putenv('PHP54_TSAN_SHARED=' . $expected)) { throw new Exception('putenv failed'); }"
            "$e = getenv('PHP54_TSAN_SHARED'); if ($e !== $expected) { throw new Exception('putenv/getenv value changed'); }"
            /* Exercise PHP's wrappers around libc's shared hostent results. */
            "$ips = gethostbynamel('localhost');"
            "if (!is_array($ips) || !in_array('127.0.0.1', $ips, true)) { throw new Exception('localhost lookup failed'); }"
            "$ip = gethostbyname('localhost'); if ($ip !== '127.0.0.1') { throw new Exception('localhost address changed'); }"
            "$host = gethostbyaddr('127.0.0.1'); if (!is_string($host) || $host === '') { throw new Exception('reverse lookup failed'); }"
            "if (function_exists('apcu_store')) {"
            "  $k = 'tsan_' . (%d %% 4);"
            "  apcu_store($k, array('i' => %d, 'r' => $r), 5);"
            "  $v = apcu_fetch($k);"
            "  if (function_exists('igbinary_serialize')) {"
            "    $b = igbinary_serialize($v);"
            "    igbinary_unserialize($b);"
            "  }"
            "}",
            w->script_dir, w->tid, w->tid, w->tid, i, w->tid, w->tid, i, i, i);

        zend_try {
            if (zend_eval_string(code, NULL, "zts_tsan_stress" TSRMLS_CC) == FAILURE) {
                w->failures++;
            }
        } zend_catch {
            w->failures++;
        } zend_end_try();

        php_request_shutdown(NULL);
    }

    ts_free_thread();
    return NULL;
}

int main(int argc, char **argv) {
    int nthreads = (argc > 1) ? atoi(argv[1]) : 8;
    int iters = (argc > 2) ? atoi(argv[2]) : 25;
    const char *script_dir = (argc > 3) ? argv[3] : "/tmp";
    int i, total_failures = 0;
    pthread_t *threads;
    worker_arg_t *args;

    if (nthreads < 1) nthreads = 1;
    if (iters < 1) iters = 1;

    PHP_EMBED_START_BLOCK(0, NULL);
    php_request_shutdown(NULL);

    threads = (pthread_t *)calloc((size_t)nthreads, sizeof(pthread_t));
    args = (worker_arg_t *)calloc((size_t)nthreads, sizeof(worker_arg_t));
    if (!threads || !args) {
        fprintf(stderr, "allocation failed\n");
        return 2;
    }

    for (i = 0; i < nthreads; i++) {
        args[i].tid = i;
        args[i].iterations = iters;
        args[i].script_dir = script_dir;
        args[i].failures = 0;
        if (pthread_create(&threads[i], NULL, worker_main, &args[i]) != 0) {
            fprintf(stderr, "pthread_create failed at %d\n", i);
            return 2;
        }
    }

    for (i = 0; i < nthreads; i++) {
        pthread_join(threads[i], NULL);
        total_failures += args[i].failures;
    }

    free(threads);
    free(args);

    /* Re-enter request state expected by PHP_EMBED_END_BLOCK shutdown */
    php_request_startup(TSRMLS_C);
    PHP_EMBED_END_BLOCK();

    printf("zts_tsan_stress: threads=%d iters=%d failures=%d\n", nthreads, iters, total_failures);
    return total_failures ? 1 : 0;
}
