--TEST--
GD WBMP decoder rejects dimensions whose base-128 encoding exceeds INT_MAX
--SKIPIF--
<?php
if (!extension_loaded('gd') || !function_exists('imagecreatefromwbmp')) {
    die('skip GD WBMP support not available');
}
if (!in_array('data', stream_get_wrappers(), true)) {
    die('skip data stream wrapper not available');
}
?>
--FILE--
<?php
/* Width bytes encode 2^32+1; a 32-bit accumulator wraps this to 1. */
$overflowed = "\0\0\x90\x80\x80\x80\x01\x01\0";
$valid = "\0\0\x01\x01\0";
foreach (array($overflowed, $valid) as $index => $data) {
    $uri = 'data://application/octet-stream;base64,' . base64_encode($data);
    $im = @imagecreatefromwbmp($uri);
    if ($index === 0) {
        var_dump($im === false);
    } else {
        var_dump($im !== false);
        if ($im !== false) {
            var_dump(imagesx($im), imagesy($im));
            imagedestroy($im);
        }
    }
    if ($index === 0 && $im !== false) {
        imagedestroy($im);
    }
}
?>
--EXPECT--
bool(true)
bool(true)
int(1)
int(1)
