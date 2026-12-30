--TEST--
User stream liveness callback cannot close the active stream
--FILE--
<?php
class LivenessCloseWrapper {
    public $context;
    function stream_open($path, $mode, $options, &$opened_path) { return true; }
    function stream_read($count) { return 'x'; }
    function stream_eof() {
        $GLOBALS['close_result'] = @fclose($GLOBALS['active_stream']);
        return true;
    }
}
stream_wrapper_register('livenessclose', 'LivenessCloseWrapper');
$active_stream = fopen('livenessclose://test', 'r');
var_dump(feof($active_stream));
var_dump($GLOBALS['close_result']);
var_dump(is_resource($active_stream));
fclose($active_stream);
?>
--EXPECT--
bool(true)
bool(false)
bool(true)
