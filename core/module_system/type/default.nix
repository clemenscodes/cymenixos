{error}: let
  derivation_presence = value: builtins.isAttrs value && (value.type or null) == "derivation";
  selection_presence = value: builtins.isAttrs value && (value.module_system_variant or null) == "selection";
  adapter_presence = value: builtins.isAttrs value && (value.module_system_variant or null) == "adapter";
  attribute_set_presence = value: builtins.isAttrs value && !(derivation_presence value) && !(selection_presence value) && !(adapter_presence value);
  finding = value:
    if builtins.isString value
    then "a text"
    else if builtins.isInt value
    then "an integer"
    else if builtins.isBool value
    then "a boolean"
    else if builtins.isFloat value
    then "a floating point number"
    else if builtins.isPath value
    then "a path"
    else if builtins.isList value
    then "a list"
    else if builtins.isFunction value
    then "a function"
    else if value == null
    then "nothing"
    else if derivation_presence value
    then "a derivation"
    else if selection_presence value
    then "an adapter of the port ${value.adapter.port.name}"
    else if adapter_presence value
    then "the adapter ${value.name} without its settings"
    else "an attribute set";
  expectations = {
    text = _: "a text";
    integer = _: "an integer";
    boolean = _: "a boolean";
    derivation = _: "a derivation";
    list = _: "a list";
    map = _: "a map";
    option = type: "nothing or ${expectation type.element}";
    enumeration = type: "a text among ${builtins.concatStringsSep ", " type.names}";
    structure = type: "a structure ${type.name}";
    adapter = type: "an adapter of the port ${type.port.name}";
  };
  expectation = type: expectations.${type.variant} type;
  conformities = {
    text = _: builtins.isString;
    integer = _: builtins.isInt;
    boolean = _: builtins.isBool;
    derivation = _: derivation_presence;
    list = _: builtins.isList;
    map = _: attribute_set_presence;
    option = _: _: true;
    enumeration = type: value: builtins.isString value && builtins.elem value type.names;
    structure = _: attribute_set_presence;
    adapter = _: selection_presence;
  };
  conformity = subject: conformities.${subject.type.variant} subject.type subject.value;
  item = {
    path,
    depth,
    type,
    value,
  }: {
    key = builtins.toJSON {inherit path depth;};
    inherit path depth type value;
  };
  field_items = parent:
    map (name:
      item {
        path = parent.path ++ [name];
        depth = parent.depth + 1;
        type = parent.type.fields.${name}.type;
        value = parent.value.${name};
      })
    (builtins.filter (name: builtins.hasAttr name parent.type.fields) (builtins.attrNames parent.value));
  child_listings = {
    text = _: [];
    integer = _: [];
    boolean = _: [];
    derivation = _: [];
    enumeration = _: [];
    list = parent:
      builtins.genList (index:
        item {
          path = parent.path ++ [index];
          depth = parent.depth + 1;
          type = parent.type.element;
          value = builtins.elemAt parent.value index;
        })
      (builtins.length parent.value);
    map = parent:
      map (name:
        item {
          path = parent.path ++ [name];
          depth = parent.depth + 1;
          type = parent.type.element;
          value = parent.value.${name};
        })
      (builtins.attrNames parent.value);
    option = parent:
      if parent.value == null
      then []
      else [
        (item {
          inherit (parent) path;
          depth = parent.depth + 1;
          type = parent.type.element;
          inherit (parent) value;
        })
      ];
    structure = field_items;
    adapter = parent: [
      (item {
        inherit (parent) path;
        depth = parent.depth + 1;
        type = parent.value.adapter.settings;
        value = parent.value.settings;
      })
    ];
  };
  children = parent:
    if conformity parent && !(port_difference parent)
    then child_listings.${parent.type.variant} parent
    else [];
  port_difference = parent: parent.type.variant == "adapter" && parent.value.adapter.port.name != parent.type.port.name;
  structure_errors = parent:
    map (name:
      error.unknown_field {
        path = parent.path ++ [name];
        structure_name = parent.type.name;
      })
    (builtins.filter (name: !(builtins.hasAttr name parent.type.fields)) (builtins.attrNames parent.value))
    ++ map (name:
      error.missing_field {
        path = parent.path ++ [name];
        structure_name = parent.type.name;
      })
    (builtins.filter (name: !(builtins.hasAttr name parent.value) && !(builtins.hasAttr "default" parent.type.fields.${name})) (builtins.attrNames parent.type.fields));
  item_errors = parent:
    if !(conformity parent)
    then [
      (error.type_mismatch {
        inherit (parent) path;
        expectation = expectation parent.type;
        finding = finding parent.value;
      })
    ]
    else if port_difference parent
    then [
      (error.port_mismatch {
        inherit (parent) path;
        expectation = parent.type.port.name;
        finding = parent.value.adapter.port.name;
      })
    ]
    else if parent.type.variant == "structure"
    then structure_errors parent
    else [];
  items = {
    type,
    value,
    path ? [],
  }:
    builtins.genericClosure {
      startSet = [
        (item {
          inherit path type value;
          depth = 0;
        })
      ];
      operator = children;
    };
  composition = compositions: arguments: let
    walked_items = items arguments;
    table = builtins.listToAttrs (map (walked_item: {
        name = walked_item.key;
        value = compositions.${walked_item.type.variant} walked_item (map (child: table.${child.key}) (children walked_item));
      })
      walked_items);
  in
    table.${(builtins.head walked_items).key};
in {
  text = {variant = "text";};
  integer = {variant = "integer";};
  boolean = {variant = "boolean";};
  derivation = {variant = "derivation";};
  list = element: {
    variant = "list";
    inherit element;
  };
  map = element: {
    variant = "map";
    inherit element;
  };
  option = element: {
    variant = "option";
    inherit element;
  };
  enumeration = names: {
    variant = "enumeration";
    inherit names;
  };
  adapter = port: {
    variant = "adapter";
    inherit port;
  };
  inherit items children composition expectation finding selection_presence;
  errors = arguments: builtins.concatMap item_errors (items arguments);
  specification_errors = arguments:
    builtins.concatMap (subject:
      builtins.concatMap (specification:
        specification.errors {
          inherit (subject) type value path;
        })
      subject.type.specifications)
    (builtins.filter (subject: subject.type.variant == "structure" && conformity subject) (items arguments));
}
