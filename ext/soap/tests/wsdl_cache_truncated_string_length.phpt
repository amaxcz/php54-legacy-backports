--TEST--
SOAP rejects a truncated string length in the disk WSDL cache
--SKIPIF--
<?php
if (!extension_loaded('soap')) die('skip SOAP extension not available');
if (!function_exists('file_put_contents')) die('skip file_put_contents not available');
?>
--FILE--
<?php
$cache_dir = sys_get_temp_dir() . '/php-soap-cache-' . uniqid();
if (!mkdir($cache_dir, 0700)) die("skip cannot create cache directory\n");
ini_set('soap.wsdl_cache_dir', $cache_dir);
ini_set('soap.wsdl_cache_enabled', '1');
$wsdl = 'file://' . realpath(dirname(__FILE__) . '/test.wsdl');
$cache = $cache_dir . '/wsdl-' . get_current_user() . '-' . md5($wsdl);
$client = new SoapClient($wsdl, array('cache_wsdl' => WSDL_CACHE_DISK));
if (!is_file($cache)) die("cache was not created\n");
$data = file_get_contents($cache);
$uri_end = 6 + PHP_INT_SIZE + 4 + strlen($wsdl);
/* Keep the cache prefix and URI, then truncate the first serialized string length. */
file_put_contents($cache, substr($data, 0, $uri_end) . "\x01\x02\x03");
$client = new SoapClient($wsdl, array('cache_wsdl' => WSDL_CACHE_DISK));
var_dump($client instanceof SoapClient);
@unlink($cache);
@rmdir($cache_dir);
?>
--EXPECT--
bool(true)
