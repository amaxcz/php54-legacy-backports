--TEST--
parse_url handles the shortest file URL without reading beyond the input
--FILE--
<?php
var_dump(parse_url('file:///'));
?>
--EXPECT--
array(2) {
  ["scheme"]=>
  string(4) "file"
  ["path"]=>
  string(1) "/"
}
