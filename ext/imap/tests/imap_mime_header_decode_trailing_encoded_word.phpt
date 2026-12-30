--TEST--
imap_mime_header_decode does not read beyond a final encoded word
--SKIPIF--
<?php if (!extension_loaded('imap')) die('skip imap extension not available'); ?>
--FILE--
<?php
$decoded = imap_mime_header_decode('=?UTF-8?Q?hello?=');
var_dump($decoded[0]->charset);
var_dump($decoded[0]->text);
?>
--EXPECT--
string(5) "UTF-8"
string(5) "hello"
