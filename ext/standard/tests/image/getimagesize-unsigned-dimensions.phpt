--TEST--
getimagesizefromstring formats unsigned PNG dimensions without signed conversion
--FILE--
<?php
$png = "\x89PNG\r\n\x1a\n" . pack('N', 13) . 'IHDR'
    . pack('N', 0x80000000) . pack('N', 2) . "\x08\x02\0\0\0";
$result = @getimagesizefromstring($png);
echo $result[0], ' ', $result[3], "\n";
?>
--EXPECT--
2147483648 width="2147483648" height="2"
