--TEST--
unserialize rejects a truncated Serializable payload length safely
--FILE--
<?php
var_dump(unserialize('C:1:"X":0'));
?>
--EXPECTF--
Warning: Insufficient data for unserializing in %s on line %d

Notice: unserialize(): Error at offset %d of %d bytes in %s on line %d
bool(false)
