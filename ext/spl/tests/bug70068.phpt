--TEST--
Bug #70068 (Dangling pointer in the unserialization of ArrayObject items)
--FILE--
<?php
$a = unserialize('a:3:{i:0;C:11:"ArrayObject":20:{x:i:0;r:3;;m:a:0:{};}i:1;d:11;i:2;S:31:"AAAAAAAABBBBCCCC\01\00\00\00\04\00\00\00\00\00\00\00\00\00\00";}');
?>
OK
--EXPECTF--
Fatal error: Uncaught exception 'UnexpectedValueException' with message 'Error at offset 10 of 20 bytes' in %sbug70068.php:%d
Stack trace:
#0 [internal function]: ArrayObject->unserialize('x:i:0;r:3;;m:a:...')
#1 %sbug70068.php(%d): unserialize('a:3:{i:0;C:11:"...')
#2 {main}
  thrown in %sbug70068.php on line %d