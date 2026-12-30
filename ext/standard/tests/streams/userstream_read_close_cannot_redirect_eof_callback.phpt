--TEST--
User stream read callback cannot redirect the following EOF callback to a replacement stream
--FILE--
<?php
class ReplacementReadCallbackWrapper {
	public $context;
	public static $eof_calls = 0;
	function stream_open($path, $mode, $options, &$opened_path) { return true; }
	function stream_read($count) { return 'R'; }
	function stream_eof() { self::$eof_calls++; return false; }
}
class TriggerReadCallbackWrapper {
	public $context;
	function stream_open($path, $mode, $options, &$opened_path) { return true; }
	function stream_read($count) {
		$GLOBALS['close_result'] = @fclose($GLOBALS['active_stream']);
		$GLOBALS['replacement_stream'] = @fopen('readcbreplacement://target', 'r');
		stream_set_chunk_size($GLOBALS['replacement_stream'], 1);
		$GLOBALS['primed'] = @fread($GLOBALS['replacement_stream'], 1);
		return 'T';
	}
	function stream_eof() { return false; }
}
stream_wrapper_register('readcbreplacement', 'ReplacementReadCallbackWrapper');
stream_wrapper_register('readcbtrigger', 'TriggerReadCallbackWrapper');
$GLOBALS['active_stream'] = fopen('readcbtrigger://active', 'r');
stream_set_chunk_size($GLOBALS['active_stream'], 1);
var_dump(@fread($GLOBALS['active_stream'], 1));
var_dump($GLOBALS['close_result']);
var_dump($GLOBALS['primed']);
var_dump(ReplacementReadCallbackWrapper::$eof_calls);
var_dump(@fread($GLOBALS['replacement_stream'], 1));
var_dump(ReplacementReadCallbackWrapper::$eof_calls);
if (is_resource($GLOBALS['replacement_stream'])) fclose($GLOBALS['replacement_stream']);
?>
--EXPECT--
string(1) "T"
bool(false)
string(1) "R"
int(1)
string(1) "R"
int(2)
