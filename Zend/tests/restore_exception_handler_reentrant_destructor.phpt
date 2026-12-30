--TEST--
restore_exception_handler is safe when the old handler destructor restores again
--FILE--
<?php
function previous_exception_handler($e) {}
class ReentrantExceptionHandler {
	function __invoke($e) {}
	function __destruct() {
		echo "destructor\n";
		restore_exception_handler();
	}
}
set_exception_handler('previous_exception_handler');
set_exception_handler(new ReentrantExceptionHandler());
var_dump(restore_exception_handler());
var_dump(restore_exception_handler());
echo "after\n";
?>
--EXPECT--
destructor
bool(true)
bool(true)
after
