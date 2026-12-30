--TEST--
serialize keeps its property traversal valid when child __sleep removes the current property
--FILE--
<?php
class SerializeParentMutation {
    public $child;
    function __construct() {
        $this->child = new SerializeChildMutation($this);
    }
}
class SerializeChildMutation {
    public $parent;
    public $value = 1;
    function __construct($parent) {
        $this->parent = $parent;
    }
    function __sleep() {
        unset($this->parent->child);
        return array('value');
    }
}
$parent = new SerializeParentMutation();
$serialized = serialize($parent);
var_dump(is_string($serialized));
var_dump(isset($parent->child));
?>
--EXPECT--
bool(true)
bool(false)
