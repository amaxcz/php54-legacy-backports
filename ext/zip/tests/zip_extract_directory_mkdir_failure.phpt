--TEST--
ZipArchive releases path state when creating an extracted directory fails
--SKIPIF--
<?php if (!extension_loaded('zip')) die('skip zip extension not loaded'); ?>
--FILE--
<?php
$zip_path = tempnam(sys_get_temp_dir(), 'php54-zip-');
$blocked_path = tempnam(sys_get_temp_dir(), 'php54-zip-dest-');
$zip = new ZipArchive();
$zip->open($zip_path, ZIPARCHIVE::OVERWRITE);
$zip->addEmptyDir('blocked/');
$zip->close();

$zip = new ZipArchive();
$zip->open($zip_path);
var_dump(@$zip->extractTo($blocked_path));
$zip->close();

unlink($zip_path);
unlink($blocked_path);
?>
--EXPECT--
bool(false)
