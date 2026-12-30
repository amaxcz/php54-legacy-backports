--TEST--
User stream read and EOF callbacks cannot close the stream being read
--FILE--
<?php
class ActiveReadCloseWrapper {
	public $context;
	function stream_open($path, $mode, $options, &$opened_path) {
		return true;
	}
	function stream_read($count) {
		global $active_stream;
	$GLOBALS['read_close_result'] = @fclose($active_stream);
		return "x";
	}
	function stream_eof() {
		global $active_stream;
	$GLOBALS['eof_close_result'] = @fclose($active_stream);
		return true;
	}
}
stream_wrapper_register('activeclose', 'ActiveReadCloseWrapper');
$active_stream = fopen('activeclose://test', 'r');
var_dump(fread($active_stream, 1));
var_dump($GLOBALS['read_close_result']);
var_dump($GLOBALS['eof_close_result']);
var_dump(is_resource($active_stream));
fclose($active_stream);
?>
--EXPECT--
string(1) "x"
bool(false)
bool(false)
bool(true)
