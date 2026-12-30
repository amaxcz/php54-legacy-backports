--TEST--
openssl_random_pseudo_bytes rejects an oversized request before a large allocation
--SKIPIF--
<?php
if (PHP_INT_SIZE < 8) die('skip requires a 64-bit build');
if (!extension_loaded('openssl')) die('skip openssl extension not loaded');
?>
--INI--
memory_limit=8M
--FILE--
<?php
var_dump(openssl_random_pseudo_bytes(2147483648));
?>
--EXPECT--
bool(false)
