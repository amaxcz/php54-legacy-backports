--TEST--
getimagesizefromstring rejects signed TIFF dimensions and accepts unsigned dimensions
--FILE--
<?php
function make_tiff($type, $width, $height) {
    return "II*\0" . pack('V', 8) . pack('v', 2)
        . pack('v', 0x0100) . pack('v', $type) . pack('V', 1) . pack('V', $width)
        . pack('v', 0x0101) . pack('v', $type) . pack('V', 1) . pack('V', $height)
        . pack('V', 0);
}
$valid = @getimagesizefromstring(make_tiff(4, 1, 1));
$invalid = @getimagesizefromstring(make_tiff(9, 0xffffffff, 0xffffffff));
var_dump(is_array($valid), $valid ? $valid[0] : false, $valid ? $valid[1] : false);
var_dump($invalid);
?>
--EXPECT--
bool(true)
int(1)
int(1)
bool(false)
