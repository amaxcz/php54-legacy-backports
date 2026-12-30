--TEST--
mb_ereg_search() rejects a position advanced past the end by an empty match
--SKIPIF--
<?php if (!extension_loaded('mbstring')) die('skip mbstring not available'); ?>
--FILE--
<?php
mb_ereg_search_init('x', 'a*');
var_dump(mb_ereg_search());
var_dump(mb_ereg_search());
var_dump(mb_ereg_search());
?>
--EXPECTF--
Warning: mb_ereg_search(): Empty regular expression in %s on line %d
bool(true)

Warning: mb_ereg_search(): Empty regular expression in %s on line %d
bool(true)

Warning: mb_ereg_search(): Position is out of range in %s on line %d
bool(false)
