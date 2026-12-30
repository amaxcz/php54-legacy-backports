--TEST--
SOAP client handles an empty HTTP header block
--SKIPIF--
<?php
if (!extension_loaded('soap') || !function_exists('pcntl_fork') || !function_exists('stream_socket_server')) {
    die('skip SOAP, pcntl, and stream sockets are required');
}
?>
--FILE--
<?php
$errno = 0;
$errstr = '';
$server = @stream_socket_server('tcp://127.0.0.1:0', $errno, $errstr);
if (!$server) {
    echo "server-failed\n";
    exit;
}
$address = stream_socket_get_name($server, FALSE);
$port = substr(strrchr($address, ':'), 1);
$pid = pcntl_fork();
if ($pid == -1) {
    fclose($server);
    echo "fork-failed\n";
    exit;
}
if ($pid == 0) {
    $client = @stream_socket_accept($server, 5);
    if (!$client) {
        fclose($server);
        exit(1);
    }
    while (($line = fgets($client)) !== FALSE && $line !== "\r\n") {
    }
    $written = fwrite($client, "\r\n");
    fflush($client);
    fclose($client);
    fclose($server);
    exit($written === 2 ? 0 : 1);
}
fclose($server);
$soap = new SoapClient(NULL, array(
    'location' => 'http://127.0.0.1:' . $port . '/',
    'uri' => 'urn:empty-header-test',
    'connection_timeout' => 5
));
try {
    @$soap->__soapCall('ping', array());
} catch (Exception $e) {
}
pcntl_waitpid($pid, $status);
var_dump(pcntl_wifexited($status) && pcntl_wexitstatus($status) === 0);
echo "completed\n";
?>
--EXPECT--
bool(true)
completed
