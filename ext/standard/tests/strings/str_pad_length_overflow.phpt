--TEST--
str_pad rejects a total result length above INT_MAX
--INI--
memory_limit=1M
--FILE--
<?php
/* Two input bytes keep the old num_pad_chars < INT_MAX check from firing. */
var_dump(@str_pad("xx", 2147483648));
?>
--EXPECT--
NULL
