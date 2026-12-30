--TEST--
quoted-printable encoder with binary mode and disabled line wrapping
--FILE--
<?php
$stream = fopen('php://temp', 'w+');
stream_filter_append($stream, 'convert.quoted-printable-encode', STREAM_FILTER_WRITE, array('binary' => true, 'line-length' => 0));
fwrite($stream, "\x01");
fflush($stream);
rewind($stream);
echo stream_get_contents($stream);
fclose($stream);
?>
--EXPECT--
=01
