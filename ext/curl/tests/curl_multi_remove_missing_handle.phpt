--TEST--
curl_multi_remove_handle does not corrupt use tracking for an unattached handle
--SKIPIF--
<?php if (!extension_loaded('curl')) die('skip curl extension not loaded'); ?>
--FILE--
<?php
$first = curl_multi_init();
$second = curl_multi_init();
$easy = curl_init();
curl_multi_remove_handle($first, $easy);
curl_multi_add_handle($second, $easy);
curl_multi_remove_handle($second, $easy);
curl_close($easy);
curl_multi_close($first);
curl_multi_close($second);
echo "ok\n";
?>
--EXPECT--
ok
