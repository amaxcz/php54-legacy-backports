--TEST--
fileinfo preserve atime does not pass a NULL pathname for stream wrappers
--SKIPIF--
<?php
if (!extension_loaded('fileinfo') || !in_array('data', stream_get_wrappers())) {
    die('skip fileinfo and data stream wrapper are required');
}
?>
--FILE--
<?php
$finfo = new finfo(FILEINFO_PRESERVE_ATIME);
var_dump(is_string($finfo->file('data://text/plain,hello')));
?>
--EXPECT--
bool(true)
