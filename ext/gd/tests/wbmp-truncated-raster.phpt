--TEST--
GD WBMP decoder rejects a truncated raster and accepts a complete 1x1 image
--SKIPIF--
<?php
if (!extension_loaded('gd') || !function_exists('imagecreatefromwbmp')) {
    die('skip GD WBMP support not available');
}
?>
--FILE--
<?php
$path = tempnam(sys_get_temp_dir(), 'php54-wbmp-');
if ($path === false) {
    die('unable to create test input');
}
file_put_contents($path, "\0\0\1\1");
$im = @imagecreatefromwbmp($path);
var_dump($im === false);
if ($im !== false) {
    imagedestroy($im);
}
file_put_contents($path, "\0\0\1\1\0");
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
