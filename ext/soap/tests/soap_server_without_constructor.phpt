--TEST--
SoapServer::getFunctions() handles an object without constructor state safely
--SKIPIF--
<?php
if (!extension_loaded('soap')) die('skip soap extension not loaded');
if (!method_exists('ReflectionClass', 'newInstanceWithoutConstructor')) {
    die('skip ReflectionClass::newInstanceWithoutConstructor() is not available');
}
?>
--FILE--
<?php
$reflection = new ReflectionClass('SoapServer');
$server = $reflection->newInstanceWithoutConstructor();
var_dump($server->getFunctions());
?>
--EXPECT--
array(0) {
}
