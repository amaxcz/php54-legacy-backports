--TEST--
mb_ereg_replace_callback() supplies an empty string for an unmatched capture
--SKIPIF--
<?php if (!extension_loaded('mbstring')) die('skip mbstring not available'); ?>
--FILE--
<?php
var_dump(mb_ereg_replace_callback('^(a)(b)?$', function ($matches) {
    return implode('|', $matches);
}, 'a'));
?>
--EXPECT--
string(4) "a|a|"
