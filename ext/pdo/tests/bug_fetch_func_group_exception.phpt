--TEST--
PDO::FETCH_FUNC with PDO::FETCH_GROUP preserves callback exceptions
--SKIPIF--
<?php if (!extension_loaded('pdo_sqlite')) die('skip pdo_sqlite not available'); ?>
--FILE--
<?php
$db = new PDO('sqlite::memory:');
$stmt = $db->query('SELECT 1 AS group_key, 2 AS value');
try {
    $stmt->fetchAll(PDO::FETCH_FUNC | PDO::FETCH_GROUP, function ($value) {
        throw new Exception('fetch callback failed');
    });
    echo "exception not propagated\n";
} catch (Exception $e) {
    echo $e->getMessage(), "\n";
}
?>
--EXPECT--
fetch callback failed
