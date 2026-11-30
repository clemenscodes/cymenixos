let
  inherit (builtins)
    elemAt
    genList
    length
    listToAttrs
    map
    toJSON
    ;
  table =
    name: value: elements:
    let
      entry = element: {
        name = name element;
        value = value element;
      };
    in
    listToAttrs (map entry elements);
  identity = value: value;
  named_values =
    names: values:
    let
      position_name = elemAt names;
      position_value = elemAt values;
      positions = genList identity (length values);
    in
    table position_name position_value positions;
  path_item = path: {
    key = toJSON path;
    inherit path;
  };
  item_key = item: item.key;
in
{
  __functor = _: table;
  inherit
    identity
    named_values
    path_item
    item_key
    ;
}
