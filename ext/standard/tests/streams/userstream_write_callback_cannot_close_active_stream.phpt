--TEST--
User stream write callback cannot close the active stream
--FILE--
<?php
class ActiveCallbackCloseWrapper {
	public $context;
	function stream_open($path, $mode, $options, &$opened_path) { return true; }
	function stream_write($data) {
		$GLOBALS['close_result'] = @fclose($GLOBALS['active_stream']);
		return strlen($data);
	}
}
stream_wrapper_register('activecallbackclose', 'ActiveCallbackCloseWrapper');
$GLOBALS['active_stream'] = fopen('activecallbackclose://active', 'w+');
var_dump(@fwrite($GLOBALS['active_stream'], 'x'));
var_dump($GLOBALS['close_result']);
var_dump(is_resource($GLOBALS['active_stream']));
if (is_resource($GLOBALS['active_stream'])) fclose($GLOBALS['active_stream']);
?>
--EXPECT--
int(1)
bool(false)
bool(true)
