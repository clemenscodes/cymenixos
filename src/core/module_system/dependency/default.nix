{ table, type }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    filter
    foldl'
    genericClosure
    hasAttr
    isAttrs
    toJSON
    ;
  inherit (table) identity item_key path_item;
  inherit (type) member;
  level_presence = value: isAttrs value && !(hasAttr "variant" value);
  walk =
    declaration:
    let
      value = path: foldl' member declaration path;
      child_names =
        path:
        let
          current = value path;
        in
        if level_presence current then attrNames current else [ ];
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
    in
    {
      inherit value child_names items;
    };
  locations =
    declaration:
    let
      inherit (walk declaration) value items;
      leaf_presence = item: !(level_presence (value item.path));
      location = item: {
        inherit (item) path;
        name = concatStringsSep "." item.path;
        type = value item.path;
      };
    in
    map location (filter leaf_presence items);
  nesting =
    declaration: location_value:
    let
      inherit (walk declaration) value child_names items;
      composed_value =
        walked_item:
        let
          inherit (walked_item) path;
          child_value = name: compositions.${toJSON (path ++ [ name ])};
        in
        if level_presence (value path) then
          table identity child_value (child_names path)
        else
          location_value (concatStringsSep "." path);
      compositions = table item_key composed_value items;
    in
    compositions.${toJSON [ ]};
in
{
  inherit locations nesting;
}
