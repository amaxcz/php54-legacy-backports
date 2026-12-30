--TEST--
openssl_random_pseudo_bytes rejects lengths larger than OpenSSL accepts
--SKIPIF--
<?php
if (PHP_INT_SIZE < 8) die('skip requires 64-bit integer size');
if (!extension_loaded('openssl')) die('skip openssl extension not loaded');
?>
--FILE--
<?php
var_dump(openssl_random_pseudo_bytes(2147483648));
?>
--EXPECT--
bool(false)
