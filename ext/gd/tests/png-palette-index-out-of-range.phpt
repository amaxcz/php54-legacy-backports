--TEST--
Reject indexed PNG pixel values outside the declared PLTE
--SKIPIF--
<?php
if (!extension_loaded('gd') || !function_exists('imagecreatefromstring') || !function_exists('gzcompress')) {
    die('skip GD PNG and zlib support required');
}
?>
--FILE--
<?php
function a78_chunk($type, $data)
{
    return pack('N', strlen($data)) . $type . $data . pack('N', crc32($type . $data));
}
function a78_png($pixel)
{
    $png = "\x89PNG\r\n\x1a\n";
    $png .= a78_chunk('IHDR', pack('NNCCCCC', 1, 1, 8, 3, 0, 0, 0));
    $png .= a78_chunk('PLTE', "\x0a\x14\x1e\xe6\x78\x28");
    $png .= a78_chunk('IDAT', gzcompress("\x00" . chr($pixel)));
    $png .= a78_chunk('IEND', '');
    return $png;
}
$valid = @imagecreatefromstring(a78_png(1));
var_dump($valid !== false);
if ($valid !== false) {
    imagedestroy($valid);
}
$invalid = @imagecreatefromstring(a78_png(200));
var_dump($invalid);
?>
--EXPECTF--
bool(true)
%s: IDAT: Read palette index exceeding num_palette
bool(false)
