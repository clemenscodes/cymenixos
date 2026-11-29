{type}: let
  compositions = {
    text = item: _: item.value;
    integer = item: _: item.value;
    boolean = item: _: item.value;
    derivation = item: _: item.value;
    enumeration = item: _: item.value;
    list = _: child_values: child_values;
    map = item: child_values:
      builtins.listToAttrs (builtins.genList (index: {
        name = builtins.elemAt (builtins.attrNames item.value) index;
        value = builtins.elemAt child_values index;
      }) (builtins.length child_values));
    option = item: child_values:
      if item.value == null
      then null
      else builtins.head child_values;
    structure = item: child_values: let
      names = builtins.filter (name: builtins.hasAttr name item.type.fields) (builtins.attrNames item.value);
      stated_values = builtins.listToAttrs (builtins.genList (index: {
        name = builtins.elemAt names index;
        value = builtins.elemAt child_values index;
      }) (builtins.length names));
      default_names = builtins.filter (name: !(builtins.hasAttr name item.value) && builtins.hasAttr "default" item.type.fields.${name}) (builtins.attrNames item.type.fields);
      default_values = builtins.listToAttrs (map (name: {
          inherit name;
          value = item.type.fields.${name}.default;
        })
        default_names);
    in
      default_values // stated_values;
    adapter = item: child_values: item.value // {settings = builtins.head child_values;};
  };
in
  type.composition compositions
