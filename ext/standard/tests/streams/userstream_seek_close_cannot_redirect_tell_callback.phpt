--TEST--
User stream seek callback cannot redirect stream_tell to a replacement stream
--FILE--
<?php
class ReplacementSeekWrapper {
	public $context;
	public static $tell_calls = 0;
	function stream_open($path, $mode, $options, &$opened_path) { return true; }
	function stream_seek($offset, $whence) { return true; }
	function stream_tell() { self::$tell_calls++; return 0; }
	function stream_read($count) { return 'R'; }
	function stream_eof() { return false; }
}
class TriggerSeekWrapper {
	public $context;
	function stream_open($path, $mode, $options, &$opened_path) { return true; }
	function stream_seek($offset, $whence) {
		$GLOBALS['close_result'] = @fclose($GLOBALS['active_stream']);
		$GLOBALS['replacement_stream'] = @fopen('seekreplacement://target', 'r');
		return true;
	}
	function stream_tell() { return 0; }
	function stream_read($count) { return 'T'; }
	function stream_eof() { return false; }
}
stream_wrapper_register('seekreplacement', 'ReplacementSeekWrapper');
stream_wrapper_register('seektrigger', 'TriggerSeekWrapper');
$GLOBALS['active_stream'] = fopen('seektrigger://active', 'r');
var_dump(@fseek($GLOBALS['active_stream'], 0));
var_dump($GLOBALS['close_result']);
var_dump(ReplacementSeekWrapper::$tell_calls);
if (is_resource($GLOBALS['active_stream'])) fclose($GLOBALS['active_stream']);
if (is_resource($GLOBALS['replacement_stream'])) fclose($GLOBALS['replacement_stream']);
?>
--EXPECT--
int(0)
bool(false)
int(0)
