--TEST--
unpack X* returns to the beginning without looping forever
--FILE--
<?php
var_dump(unpack('Cfirst/X*/Csecond', "\x01\x02"));
?>
--EXPECT--
array(2) {
  ["first"]=>
  int(1)
  ["second"]=>
  int(1)
}
