--TEST--
A rejected multipart file field does not suppress later valid uploads
--INI--
file_uploads=1
--POST_RAW--
Content-Type: multipart/form-data; boundary=----php-boundary
------php-boundary
Content-Disposition: form-data; name="bad["; filename="ignored.txt"

ignored
------php-boundary
Content-Disposition: form-data; name="good"; filename="accepted.txt"

accepted
------php-boundary--
--FILE--
<?php
var_dump(isset($_FILES['good']));
if (isset($_FILES['good'])) {
    var_dump($_FILES['good']['name']);
}
?>
--EXPECT--
bool(true)
string(12) "accepted.txt"
