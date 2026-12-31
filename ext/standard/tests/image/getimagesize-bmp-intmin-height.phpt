--TEST--
getimagesize preserves BMP height magnitude for INT32_MIN without signed overflow
--FILE--
<?php
function a70b_get_info($heightBytes) {
    $header = '424d360000000000000036000000';
    $dib = '2800000001000000' . $heightBytes .
        '01001800000000000000000000000000000000000000000000000000';
    $bytes = hex2bin($header . $dib);
    $uri = 'data://application/octet-stream;base64,' . base64_encode($bytes);
    return getimagesize($uri);
}

foreach (array('02000000', 'feffffff', '00000080') as $heightBytes) {
    $info = a70b_get_info($heightBytes);
    if (!is_array($info)) {
        echo "invalid\n";
        continue;
    }
    printf("height_bytes=%s dimensions=%dx%d formatted=%s\n",
        $heightBytes, $info[0], $info[1], $info[3]);
}
?>
--EXPECT--
height_bytes=02000000 dimensions=1x2 formatted=width="1" height="2"
height_bytes=feffffff dimensions=1x2 formatted=width="1" height="2"
height_bytes=00000080 dimensions=1x2147483648 formatted=width="1" height="2147483648"
