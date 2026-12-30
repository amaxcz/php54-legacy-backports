--TEST--
mysqli_poll handles a NULL read array when the error array is present
--SKIPIF--
<?php
if (!extension_loaded('mysqli') || !function_exists('mysqli_poll')) die('skip mysqli extension not available');
?>
--FILE--
<?php
$read = NULL;
$error = array();
$dontPoll = array();
if (@mysqli_poll($read, $error, $dontPoll, 0) !== false) {
    echo "unexpected result\n";
}
echo "completed\n";
?>
--EXPECT--
completed
