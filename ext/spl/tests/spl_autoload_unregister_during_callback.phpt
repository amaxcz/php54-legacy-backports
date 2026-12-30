--TEST--
spl_autoload_unregister during active autoload dispatch
--FILE--
<?php
function first_audit_loader($class) {
	echo "first\n";
	spl_autoload_unregister('first_audit_loader');
	spl_autoload_unregister('second_audit_loader');
}
function second_audit_loader($class) {
	echo "second\n";
}
spl_autoload_register('first_audit_loader');
spl_autoload_register('second_audit_loader');
var_dump(class_exists('MissingAuditClassOne'));
echo "after first\n";

function remove_all_audit_loaders($class) {
	echo "remove all\n";
	spl_autoload_unregister('spl_autoload_call');
}
spl_autoload_register('remove_all_audit_loaders');
var_dump(class_exists('MissingAuditClassTwo'));
echo "after all\n";
?>
--EXPECT--
first
bool(false)
after first
remove all
bool(false)
after all
