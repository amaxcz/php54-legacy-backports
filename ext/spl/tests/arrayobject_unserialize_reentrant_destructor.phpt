--TEST--
ArrayObject::unserialize detaches its old storage before running element destructors
--FILE--
<?php
class ReenterArrayObjectUnserialize
{
	public function __destruct()
	{
		static $entered = false;
		if (!$entered) {
			$entered = true;
			$GLOBALS['target']->unserialize('x:i:0;a:0:{};m:a:0:{}');
		}
	}
}

$GLOBALS['target'] = new ArrayObject(array(new ReenterArrayObjectUnserialize()));
$GLOBALS['target']->unserialize('x:i:0;a:1:{s:1:"k";i:42;};m:a:0:{}');
var_dump($GLOBALS['target']['k']);
?>
--EXPECT--
int(42)
