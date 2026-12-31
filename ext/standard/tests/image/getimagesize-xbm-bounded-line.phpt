--TEST--
getimagesize rejects an unknown newline-free input without unbounded XBM line allocation
--INI--
memory_limit=12M
--FILE--
<?php
$path = tempnam(sys_get_temp_dir(), 'php-xbm-line-');
register_shutdown_function(function () use (&$path) {
    if ($path && file_exists($path)) {
        unlink($path);
    }
});
$fp = fopen($path, 'wb');
$chunk = str_repeat('A', 8192);
for ($i = 0; $i < 1024; $i++) {
    fwrite($fp, $chunk);
}
fclose($fp);
var_dump(getimagesize($path));
/* A binary NUL must not make a chunk of an overlong line look complete. */
$fp = fopen($path, 'wb');
fwrite($fp, "#define hidden_width 1\0" . str_repeat('A', 2048) . "#define hidden_height 1\n");
fwrite($fp, "#define sample_height 1\n");
fclose($fp);
var_dump(getimagesize($path));
file_put_contents($path, "#define sample_width 1\n#define sample_height 1\nstatic unsigned char sample_bits[] = { 0x00 };\n");
$info = getimagesize($path);
echo 'valid-xbm=', $info[0], 'x', $info[1], "\n";
?>
--EXPECT--
bool(false)
bool(false)
valid-xbm=1x1
