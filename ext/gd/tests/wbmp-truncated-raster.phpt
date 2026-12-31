--TEST--
GD WBMP decoder rejects a truncated raster and accepts a complete 1x1 image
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
$truncated = "\0\0\1\1";
$complete = "\0\0\1\1\0";
foreach (array($truncated, $complete) as $index => $data) {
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
