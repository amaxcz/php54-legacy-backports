--TEST--
XML-RPC rejects short dateTime values without reading beyond the input
--SKIPIF--
<?php if (!extension_loaded("xmlrpc")) print "skip"; ?>
--FILE--
<?php
foreach (array('1-0', '10') as $datetime) {
    $xml = '<?xml version="1.0"?><methodResponse><params><param><value><dateTime.iso8601>' . $datetime . '</dateTime.iso8601></value></param></params></methodResponse>';
    xmlrpc_decode($xml);
}
echo "completed\n";
?>
--EXPECT--
completed
