--TEST--
User stream EOF callback cannot corrupt a reused 12-property object
--FILE--
<?php
class LivenessGroomMarker {
	public $p0 = 0x41414141;
	public $p1 = 0x41414141;
	public $p2 = 0x41414141;
	public $p3 = 0x41414141;
	public $p4 = 0x41414141;
	public $p5 = 0x41414141;
	public $p6 = 0x41414141;
	public $p7 = 0x41414141;
	public $p8 = 0x41414141;
	public $p9 = 0x41414141;
	public $p10 = 0x41414141;
	public $p11 = 0x41414141;
}
class LivenessObjectGroomWrapper {
	public $context;
	function stream_open($path, $mode, $options, &$opened_path) { return true; }
	function stream_read($count) { return 'R'; }
	function stream_eof() {
		$GLOBALS['close_result'] = @fclose($GLOBALS['active_stream']);
		$GLOBALS['marker'] = new LivenessGroomMarker();
		return true;
	}
}
stream_wrapper_register('livenessobject', 'LivenessObjectGroomWrapper');
$GLOBALS['active_stream'] = fopen('livenessobject://active', 'r');
@feof($GLOBALS['active_stream']);
var_dump($GLOBALS['close_result']);
var_dump(gettype($GLOBALS['marker']->p4));
?>
--EXPECT--
bool(false)
string(7) "integer"
