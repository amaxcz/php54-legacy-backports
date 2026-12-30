--TEST--
imagecreatefromxbm rejects a non-hex pixel value
--SKIPIF--
<?php if (!extension_loaded('gd') || !function_exists('imagecreatefromxbm')) die('skip XBM support not available'); ?>
--FILE--
<?php
$file = tempnam(sys_get_temp_dir(), 'xbm');
file_put_contents($file, "#define test_width 1\n#define test_height 1\nstatic unsigned char test_bits[] = { 0xGG };\n");
var_dump(@imagecreatefromxbm($file));
unlink($file);
?>
--EXPECT--
bool(false)
