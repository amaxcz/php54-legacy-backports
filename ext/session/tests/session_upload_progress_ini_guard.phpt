--TEST--
Session INI settings cannot change at runtime while upload progress is enabled
--INI--
session.upload_progress.enabled=1
session.serialize_handler=php_binary
session.save_handler=files
session.save_path=
session.name=PHPSESSID
session.cookie_lifetime=0
session.use_trans_sid=0
--SKIPIF--
<?php include('skipif.inc'); ?>
--FILE--
<?php
var_dump(@ini_set('session.serialize_handler', 'php'));
var_dump(ini_get('session.serialize_handler'));
var_dump(@ini_set('session.save_handler', 'user'));
var_dump(ini_get('session.save_handler'));
var_dump(@ini_set('session.save_path', '/tmp'));
var_dump(ini_get('session.save_path'));
var_dump(@ini_set('session.name', 'OTHERID'));
var_dump(ini_get('session.name'));
var_dump(@ini_set('session.cookie_lifetime', '3600'));
var_dump(ini_get('session.cookie_lifetime'));
var_dump(@ini_set('session.use_trans_sid', '1'));
var_dump(ini_get('session.use_trans_sid'));
@ini_restore('session.serialize_handler');
var_dump(ini_get('session.serialize_handler'));
?>
--EXPECT--
bool(false)
string(10) "php_binary"
bool(false)
string(5) "files"
bool(false)
string(0) ""
bool(false)
string(9) "PHPSESSID"
bool(false)
string(1) "0"
bool(false)
string(1) "0"
string(10) "php_binary"
