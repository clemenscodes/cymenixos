{ table, type }:
let
  inherit (builtins) attrNames head;
  inherit (table) named_values;
  leaf_value = item: _: item.value;
  map_value = item: named_values (attrNames item.value);
  structure_value = item: named_values (type.filled_child_names item);
  option_value =
    item: child_values: if item.value == null then null else head child_values;
  compositions = {
    text = leaf_value;
    integer = leaf_value;
    boolean = leaf_value;
    derivation = leaf_value;
    opaque = leaf_value;
    file = item: _: "${item.value}";
    enumeration = leaf_value;
    entry = leaf_value;
    selection = leaf_value;
    port = leaf_value;
    list = _: child_values: child_values;
    map = map_value;
    option = option_value;
    structure = structure_value;
  };
in
type.filled_composition compositions
