--TEST--
SOAP client rejects a gzip response shorter than its header
--SKIPIF--
<?php
if (!extension_loaded('soap')) die('skip SOAP extension not available');
if (!extension_loaded('zlib')) die('skip zlib extension not available');
require_once dirname(__FILE__) . '/../../standard/tests/http/server-8.0.inc';
http_server_skipif();
?>
--FILE--
<?php
require_once dirname(__FILE__) . '/../../standard/tests/http/server-8.0.inc';

function short_gzip_response($server) {
    $response = "HTTP/1.1 200 OK\r\n" .
        "Content-Type: text/xml; charset=utf-8\r\n" .
        "Content-Encoding: gzip\r\n" .
        "Content-Length: 9\r\n" .
        "Connection: close\r\n\r\n" .
        "123456789";
    return array('data://text/plain,' . rawurlencode($response));
}

$server = http_server('short_gzip_response');
try {
    $client = new SoapClient(NULL, array(
        'location' => $server['uri'],
        'uri' => 'urn:php54-test',
        'compression' => SOAP_COMPRESSION_ACCEPT | SOAP_COMPRESSION_GZIP,
        'exceptions' => true,
    ));
    $client->__soapCall('probe', array());
    echo "unexpected success\n";
} catch (SoapFault $e) {
    echo $e->faultstring, "\n";
}
http_server_kill($server['pid']);
?>
--EXPECT--
Can't uncompress compressed response
