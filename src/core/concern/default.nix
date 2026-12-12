{ module_system, error }:
let
  inherit (builtins)
    attrNames
    filter
    foldl'
    genericClosure
    removeAttrs
    toJSON
    ;
  inherit (module_system) overlay table type;
  inherit (table) identity item_key path_item;
  inherit (type) attribute_set_presence member;
  stated_values =
    exception:
    let
      value = path: foldl' member exception path;
      set_names =
        path:
        let
          current = value path;
          set_presence = name: attribute_set_presence current.${name};
        in
        filter set_presence (attrNames current);
      child_items =
        parent:
        let
          child = name: path_item (parent.path ++ [ name ]);
        in
        map child (set_names parent.path);
      items = genericClosure {
        startSet = [ (path_item [ ]) ];
        operator = child_items;
      };
      composed_value =
        walked_item:
        let
          inherit (walked_item) path;
          current = value path;
          value_presence = name: current.${name} != null;
          stated_names = filter value_presence (attrNames current);
          child_key = name: toJSON (path ++ [ name ]);
          child_value =
            name:
            if attribute_set_presence current.${name} then
              compositions.${child_key name}
            else
              current.${name};
          stated_children = table identity child_value stated_names;
          empty_presence = name: stated_children.${name} == { };
          empty_names = filter empty_presence stated_names;
        in
        removeAttrs stated_children empty_names;
      compositions = table item_key composed_value items;
    in
    compositions.${toJSON [ ]};
in
{
  port,
  interface,
  exception,
  path,
}:
let
  declination = exception.presence or null == "absence";
  overlay_exception = removeAttrs exception [ "presence" ];
  stated_exception = stated_values overlay_exception;
  exception_presence = stated_exception != { };
  absence_error = error.absence.concern {
    inherit path;
    inherit (port) key;
  };
  value =
    if interface == null || declination then
      null
    else
      overlay {
        base = interface;
        value = stated_exception;
      };
  errors =
    if interface == null && exception_presence then [ absence_error ] else [ ];
in
{
  inherit value errors;
}
