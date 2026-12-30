--TEST--
array_multisort() remains safe when __toString() mutates the source array
--FILE--
<?php
class MultiSortMutator {
    public $value;
    function __construct($value) { $this->value = $value; }
    function __toString() {
        global $values;
        unset($values[0]);
        return $this->value;
    }
}
$values = array(new MultiSortMutator('b'), new MultiSortMutator('a'), new MultiSortMutator('c'));
var_dump(array_multisort($values, SORT_STRING));
foreach ($values as $value) {
    echo $value->value;
}
echo "\n";
?>
--EXPECT--
bool(true)
abc
