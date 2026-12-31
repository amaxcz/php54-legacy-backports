--TEST--
getimagesizefromstring rejects JPEG2000 SIZ when component fields are missing
--FILE--
<?php
$jpc = "\xff\x4f\xff\x51" . pack('n', 41) . pack('n', 0)
    . pack('N', 2) . pack('N', 2) . str_repeat("\0", 24) . pack('n', 1);
var_dump(@getimagesizefromstring($jpc));
?>
--EXPECT--
bool(false)
