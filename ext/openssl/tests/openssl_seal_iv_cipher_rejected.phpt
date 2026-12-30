--TEST--
openssl_seal rejects IV ciphers and preserves no-IV cipher support
--SKIPIF--
<?php
if (!extension_loaded('openssl')) die('skip openssl extension not loaded');
$methods = array_map('strtolower', openssl_get_cipher_methods(true));
if (!in_array('aes-128-cbc', $methods, true)) die('skip aes-128-cbc not available');
if (!in_array('aes-128-ecb', $methods, true)) die('skip aes-128-ecb not available');
?>
--FILE--
<?php
$pub = 'file://' . __DIR__ . '/public.key';
$priv = 'file://' . __DIR__ . '/private.key';
$sealed = 'sentinel';
$ekeys = array('sentinel');
var_dump(openssl_seal('A', $sealed, $ekeys, array($pub), 'aes-128-cbc'));
var_dump($sealed, $ekeys);

$sealed2 = null;
$ekeys2 = null;
$len = openssl_seal('hello', $sealed2, $ekeys2, array($pub), 'aes-128-ecb');
$opened = null;
var_dump($len > 0);
var_dump(openssl_open($sealed2, $opened, $ekeys2[0], $priv, 'aes-128-ecb'));
var_dump($opened);
?>
--EXPECTF--
Warning: openssl_seal(): Cipher algorithms requiring an IV are not supported by openssl_seal() in %s on line %d
bool(false)
string(8) "sentinel"
array(1) {
  [0]=>
  string(8) "sentinel"
}
bool(true)
bool(true)
string(5) "hello"
