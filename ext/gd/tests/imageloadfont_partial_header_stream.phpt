--TEST--
imageloadfont handles short reads from a stream wrapper
--SKIPIF--
<?php if (!extension_loaded('gd')) die('skip gd not available'); ?>
--FILE--
<?php
class PartialFontStream {
    public $context;
    private $data;
    private $position = 0;
    function stream_open($path, $mode, $options, &$opened_path) {
        $this->data = pack('l4', 1, 32, 1, 1) . "\0";
        return true;
    }
    function stream_read($count) {
        $chunk = substr($this->data, $this->position, 1);
        $this->position += strlen($chunk);
        return $chunk;
    }
    function stream_eof() { return $this->position >= strlen($this->data); }
    function stream_stat() { return array(); }
    function stream_tell() { return $this->position; }
    function stream_seek($offset, $whence = SEEK_SET) {
        if ($whence == SEEK_SET) {
            $this->position = $offset;
        } elseif ($whence == SEEK_CUR) {
            $this->position += $offset;
        } elseif ($whence == SEEK_END) {
            $this->position = strlen($this->data) + $offset;
        } else {
            return false;
        }
        return $this->position >= 0;
    }
}
stream_wrapper_register('partialfont', 'PartialFontStream');
$font = @imageloadfont('partialfont://font');
var_dump(is_int($font) && $font > 0);
?>
--EXPECT--
bool(true)
