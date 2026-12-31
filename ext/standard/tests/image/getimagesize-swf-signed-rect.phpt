--TEST--
getimagesizefromstring decodes signed SWF RECT coordinates before calculating dimensions
--FILE--
<?php
$rectBits = '00111' . '1101100' . '0010100' . '0000000' . '0101000';
$rectBits .= str_repeat('0', (8 - (strlen($rectBits) % 8)) % 8);
$rect = '';
for ($i = 0; $i < strlen($rectBits); $i += 8) {
    $rect .= chr(bindec(substr($rectBits, $i, 8)));
}
$swf = 'FWS' . chr(6) . pack('V', 43) . $rect . str_repeat("\0", 30);
$result = @getimagesizefromstring($swf);
echo $result[0], 'x', $result[1], "\n";
?>
--EXPECT--
2x2
