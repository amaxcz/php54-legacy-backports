--TEST--
Phar - bug #70433 - Uninitialized pointer in phar_make_dirstream when zip entry filename is "/"
--SKIPIF--
<?php if (!extension_loaded("phar") || !extension_loaded("zlib")) die("skip"); ?>
--FILE--
<?php
$phar = new PharData(__DIR__."/bug70433.zip");
var_dump($phar);
$meta = $phar->getMetadata();
var_dump($meta);
?>
DONE
--EXPECTF--
Fatal error: Uncaught exception 'UnexpectedValueException' with message 'phar error: end of central directory not found in zip-based phar "%sbug70433.zip"' in %sbug70433.php:%d
Stack trace:
#0 %sbug70433.php(%d): PharData->__construct('%s')
#1 {main}
  thrown in %sbug70433.php on line %d
