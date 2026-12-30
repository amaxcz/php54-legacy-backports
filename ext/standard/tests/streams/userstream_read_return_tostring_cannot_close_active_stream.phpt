--TEST--
User stream read return conversion cannot close the active stream
--FILE--
<?php
class CloseOnString {
    function __toString() {
        $GLOBALS['stringify_close_result'] = @fclose($GLOBALS['active_stream']);
        return 'x';
    }
}
class StringifyCloseWrapper {
    public $context;
    function stream_open($path, $mode, $options, &$opened_path) { return true; }
    function stream_read($count) { return new CloseOnString(); }
    function stream_eof() { return false; }
}
stream_wrapper_register('stringifyclose', 'StringifyCloseWrapper');
$active_stream = fopen('stringifyclose://test', 'r');
var_dump(fread($active_stream, 1));
var_dump($GLOBALS['stringify_close_result']);
var_dump(is_resource($active_stream));
fclose($active_stream);
?>
--EXPECT--
string(1) "x"
bool(false)
bool(true)
