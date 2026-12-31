--TEST--
getimagesizefromstring rejects an incomplete JPEG SOF and accepts complete fields
--FILE--
<?php
$truncated = "\xff\xd8\xff\xc0" . pack('n', 8) . "\x08\x00\x01";
$complete = "\xff\xd8\xff\xc0" . pack('n', 8) . "\x08\x00\x01\x00\x01\x01";
var_dump(@getimagesizefromstring($truncated));
$info = @getimagesizefromstring($complete);
var_dump(is_array($info), $info ? $info[0] : false, $info ? $info[1] : false);
?>
--EXPECT--
bool(false)
bool(true)
int(1)
int(1)
