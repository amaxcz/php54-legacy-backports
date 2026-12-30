--TEST--
http_build_query handles nested numeric keys without a numeric prefix
--FILE--
<?php
echo http_build_query(array(array('nested'))), "\n";
?>
--EXPECT--
0%5B0%5D=nested
