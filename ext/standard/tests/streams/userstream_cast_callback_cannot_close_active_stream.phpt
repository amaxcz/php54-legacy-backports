--TEST--
User stream cast callback cannot close the active stream
--FILE--
<?php
class CastCloseWrapper {
    public $context;
    function stream_open($path, $mode, $options, &$opened_path) { return true; }
    function stream_cast($castas) {
        $GLOBALS['close_result'] = @fclose($GLOBALS['active_stream']);
        return $GLOBALS['socket_pair'][0];
    }
    function stream_read($count) { return 'R'; }
    function stream_eof() { return false; }
}
stream_wrapper_register('castclose', 'CastCloseWrapper');
$GLOBALS['socket_pair'] = stream_socket_pair(STREAM_PF_UNIX, STREAM_SOCK_STREAM, STREAM_IPPROTO_IP);
$GLOBALS['active_stream'] = fopen('castclose://active', 'r');
$read = array($GLOBALS['active_stream']);
$write = NULL;
$except = NULL;
var_dump(@stream_select($read, $write, $except, 0));
var_dump($GLOBALS['close_result']);
var_dump(is_resource($GLOBALS['active_stream']));
if (is_resource($GLOBALS['active_stream'])) fclose($GLOBALS['active_stream']);
fclose($GLOBALS['socket_pair'][0]);
fclose($GLOBALS['socket_pair'][1]);
?>
--EXPECT--
int(0)
bool(false)
bool(true)
