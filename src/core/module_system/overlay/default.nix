{ table, type }:
{
  base,
  value,
}:
let
  inherit (builtins)
    attrNames
    foldl'
    genericClosure
    toJSON
    ;
  inherit (table) identity item_key path_item;
  inherit (type) attribute_set_presence member;
  base_value = path: foldl' member base path;
  stated_value = path: foldl' member value path;
  descent =
    path:
    attribute_set_presence (base_value path)
    && attribute_set_presence (stated_value path);
  child_names =
    path:
    let
      stated_names = attrNames (stated_value path);
    in
    if descent path then stated_names else [ ];
  children =
    parent:
    let
      child = name: path_item (parent.path ++ [ name ]);
    in
    map child (child_names parent.path);
  items = genericClosure {
    startSet = [ (path_item [ ]) ];
    operator = children;
  };
  composed_value =
    walked_item:
    let
      inherit (walked_item) path;
      child_value = name: compositions.${toJSON (path ++ [ name ])};
      child_values = table identity child_value (child_names path);
    in
    if descent path then base_value path // child_values else stated_value path;
  compositions = table item_key composed_value items;
in
compositions.${toJSON [ ]}
