--TEST--
GD WBMP decoder rejects dimensions whose base-128 encoding exceeds INT_MAX
--SKIPIF--
<?php
if (!extension_loaded('gd') || !function_exists('imagecreatefromwbmp')) {
    die('skip GD WBMP support not available');
}
?>
--FILE--
<?php
/* Width bytes encode 2^32+1; a 32-bit accumulator wraps this to 1. */
$path = tempnam(sys_get_temp_dir(), 'php54-wbmp-');
if ($path === false) {
    die('unable to create test input');
}
file_put_contents($path, "\0\0\x90\x80\x80\x80\x01\x01\0");
$im = @imagecreatefromwbmp($path);
var_dump($im === false);
if ($im !== false) {
    imagedestroy($im);
}
file_put_contents($path, "\0\0\x01\x01\0");
$im = @imagecreatefromwbmp($path);
var_dump($im !== false);
if ($im !== false) {
    var_dump(imagesx($im), imagesy($im));
    imagedestroy($im);
}
unlink($path);
?>
--EXPECT--
bool(true)
bool(true)
int(1)
int(1)
