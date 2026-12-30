--TEST--
User stream liveness callback cannot corrupt a replacement stream
--FILE--
<?php
class ReplacementStreamWrapper {
    public $context;
    public static $eof_calls = 0;
    function stream_open($path, $mode, $options, &$opened_path) { return true; }
    function stream_read($count) { return 'r'; }
    function stream_eof() {
        self::$eof_calls++;
        return false;
    }
}
class TriggerStreamWrapper {
    public $context;
    function stream_open($path, $mode, $options, &$opened_path) { return true; }
    function stream_read($count) { return 't'; }
    function stream_eof() {
        $GLOBALS['close_result'] = @fclose($GLOBALS['active_stream']);
        $GLOBALS['replacement_stream'] = fopen('replacement://target', 'r');
        return true;
    }
}
stream_wrapper_register('replacement', 'ReplacementStreamWrapper');
stream_wrapper_register('trigger', 'TriggerStreamWrapper');
$active_stream = fopen('trigger://active', 'r');
$GLOBALS['active_stream'] = $active_stream;
var_dump(@feof($active_stream));
var_dump($GLOBALS['close_result']);
var_dump(is_resource($GLOBALS['replacement_stream']));
var_dump(@feof($GLOBALS['replacement_stream']));
var_dump(ReplacementStreamWrapper::$eof_calls);
if (is_resource($active_stream)) fclose($active_stream);
if (is_resource($GLOBALS['replacement_stream'])) fclose($GLOBALS['replacement_stream']);
?>
--EXPECT--
bool(true)
bool(false)
bool(true)
bool(false)
int(1)
