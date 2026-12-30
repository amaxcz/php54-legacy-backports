--TEST--
GD2 rejects a negative compressed chunk size before allocation or read
--SKIPIF--
<?php
if (!function_exists('imagecreatefromstring') || !defined('IMG_GD2')) die('skip GD2 support not available');
?>
--FILE--
<?php
$data = pack('a4', 'gd2') . pack('n', 2) . pack('n', 1) . pack('n', 1) . pack('n', 64) . pack('n', 2) . pack('n', 1) . pack('n', 1) . pack('N', 0) . pack('N', -1);
var_dump(@imagecreatefromstring($data));
?>
--EXPECT--
bool(false)
