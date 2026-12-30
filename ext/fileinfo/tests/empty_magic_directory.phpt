--TEST--
fileinfo can open an empty magic directory
--FILE--
<?php
$dir = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'php-empty-magic-' . uniqid();
if (!mkdir($dir, 0700)) {
    die("failed to create test directory\n");
}
$finfo = @finfo_open(FILEINFO_NONE, $dir);
var_dump(is_resource($finfo));
if (is_resource($finfo)) {
    finfo_close($finfo);
}
rmdir($dir);
?>
--EXPECT--
bool(true)
