--TEST--
pack() and unpack() reject repetition counts that exceed int range
--FILE--
<?php
var_dump(@pack('C999999999999999999999', 1));
var_dump(@unpack('C999999999999999999999', "\0"));
var_dump(@pack('C2147483647', 1));
var_dump(@unpack('C2147483647', "\0"));
?>
--EXPECT--
bool(false)
bool(false)
bool(false)
bool(false)
