--TEST--
Bug #60723  (error_log error time has changed to UTC ignoring default timezo)
--INI--
date.timezone=ASIA/Chongqing
log_errors=On
--FILE--
<?php
$dir = dirname(__FILE__);
$log = $dir . "/tmp.err";
ini_set("error_log", $log);
echo $aa;
error_log("dummy");
readfile($log);
unlink($log);
?>
--EXPECTF--
Warning: main(): Invalid date.timezone value 'ASIA/Chongqing', we selected the timezone 'UTC' for now. in %sbug60723.php on line %d

Notice: Undefined variable: aa in %sbug60723.php on line %d

Warning: error_log(): Invalid date.timezone value 'ASIA/Chongqing', we selected the timezone 'UTC' for now. in %sbug60723.php on line %d
[%s UTC] PHP Notice:  Undefined variable: aa in %sbug60723.php on line %d
[%s UTC] dummy
