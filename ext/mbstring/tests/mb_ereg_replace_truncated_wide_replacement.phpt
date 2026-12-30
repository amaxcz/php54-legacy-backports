--TEST--
mb_ereg_replace does not read past a truncated wide replacement character
--SKIPIF--
<?php
if (!extension_loaded('mbstring')) die('skip mbstring not available');
?>
--FILE--
<?php
mb_regex_encoding('UTF-32BE');
$pattern = chr(0) . chr(0) . chr(0) . 'x';
$replacement = chr(0) . chr(0) . chr(0) . 'A' . chr(0);
$result = mb_ereg_replace($pattern, $replacement, $pattern);
var_dump(strlen($result));
?>
--EXPECT--
int(5)
