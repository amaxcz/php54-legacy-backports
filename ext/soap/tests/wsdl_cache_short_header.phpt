--TEST--
SOAP rejects a truncated disk WSDL cache header before parsing it
--SKIPIF--
<?php
if (!extension_loaded('soap')) die('skip SOAP extension not available');
?>
--FILE--
<?php
$cache_dir = sys_get_temp_dir() . '/php-soap-cache-' . uniqid();
if (!mkdir($cache_dir, 0700)) die("skip cannot create cache directory\n");
ini_set('soap.wsdl_cache_dir', $cache_dir);
ini_set('soap.wsdl_cache_enabled', '1');
$wsdl = 'file://' . dirname(__FILE__) . '/test.wsdl';
$cache = $cache_dir . '/wsdl-' . get_current_user() . '-' . md5($wsdl);
file_put_contents($cache, 'wsdl');
$client = new SoapClient($wsdl, array('cache_wsdl' => WSDL_CACHE_DISK));
var_dump($client instanceof SoapClient);
@unlink($cache);
@rmdir($cache_dir);
?>
--EXPECT--
bool(true)
