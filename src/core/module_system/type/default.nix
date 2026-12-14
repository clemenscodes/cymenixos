{ error, table }:
let
  inherit (table) item_key;
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    elem
    elemAt
    filter
    genList
    genericClosure
    hasAttr
    head
    isAttrs
    isBool
    isFloat
    isFunction
    isInt
    isList
    isPath
    isString
    length
    toJSON
    ;
  derivation_presence =
    value: isAttrs value && (value.type or null) == "derivation";
  attribute_set_presence = value: isAttrs value && !(derivation_presence value);
  port_presence =
    value:
    attribute_set_presence value && (value.module_system_variant or null) == "port";
  member =
    current: name:
    if attribute_set_presence current then current.${name} or null else null;
  finding =
    value:
    if isString value then
      "a text"
    else if isInt value then
      "an integer"
    else if isBool value then
      "a boolean"
    else if isFloat value then
      "a floating point number"
    else if isPath value then
      "a path"
    else if isList value then
      "a list"
    else if isFunction value then
      "a function"
    else if value == null then
      "nothing"
    else if derivation_presence value then
      "a derivation"
    else
      "an attribute set";
  port_key = type: type.port.key or "without a key";
  dependency_port = type: "port ${port_key type} of a dependency";
  expectations = {
    text = _: "a text";
    integer = _: "an integer";
    boolean = _: "a boolean";
    derivation = _: "a derivation";
    file = _: "a file, as a path or a text";
    opaque = _: "any value";
    realizations = type: "the realizations ${type.channel} of the system";
    list = _: "a list";
    map = _: "a map";
    option = type: "nothing or ${expectation type.element}";
    enumeration = type: "a text among ${concatStringsSep ", " type.names}";
    structure = type: "a structure ${type.name}";
    entry = _: "the name of an entry";
    selection = _: "the name of a selected adapter";
    port = _: "a port";
    adapter = type: "an adapter of ${dependency_port type}";
    collection = type: "the collection of ${dependency_port type}";
    enclosing = type: "the enclosing node of ${dependency_port type}";
  };
  expectation = type: expectations.${type.variant} type;
  refusal = _: _: false;
  conformities = {
    text = _: isString;
    integer = _: isInt;
    boolean = _: isBool;
    derivation = _: derivation_presence;
    file = _: value: isPath value || isString value;
    opaque = _: _: true;
    realizations = refusal;
    list = _: isList;
    map = _: attribute_set_presence;
    option = _: _: true;
    enumeration = type: value: isString value && elem value type.names;
    structure = _: attribute_set_presence;
    entry = _: isString;
    selection = _: isString;
    port = _: port_presence;
    adapter = refusal;
    collection = refusal;
    enclosing = refusal;
  };
  conformity =
    subject: conformities.${subject.type.variant} subject.type subject.value;
  item =
    {
      path,
      depth,
      type,
      value,
    }:
    {
      key = toJSON { inherit path depth; };
      inherit
        path
        depth
        type
        value
        ;
    };
  child =
    parent: element_path: element_type: element_value:
    item {
      path = element_path;
      depth = parent.depth + 1;
      type = element_type;
      value = element_value;
    };
  named_child =
    parent: element_type: name:
    child parent (parent.path ++ [ name ]) element_type parent.value.${name};
  field_items =
    parent:
    let
      inherit (parent.type) fields;
      field_presence = name: hasAttr name fields;
      stated_fields = filter field_presence (attrNames parent.value);
      field_item = name: named_child parent fields.${name}.type name;
    in
    map field_item stated_fields;
  leaf_listing = _: [ ];
  list_items =
    parent:
    let
      element_item =
        index:
        child parent (parent.path ++ [ index ]) parent.type.element (
          elemAt parent.value index
        );
    in
    genList element_item (length parent.value);
  map_items =
    parent:
    let
      entry_item = name: named_child parent parent.type.element name;
    in
    map entry_item (attrNames parent.value);
  option_items =
    parent:
    if parent.value == null then
      [ ]
    else
      [ (child parent parent.path parent.type.element parent.value) ];
  child_listings = {
    text = leaf_listing;
    integer = leaf_listing;
    boolean = leaf_listing;
    derivation = leaf_listing;
    file = leaf_listing;
    enumeration = leaf_listing;
    entry = leaf_listing;
    selection = leaf_listing;
    port = leaf_listing;
    adapter = leaf_listing;
    collection = leaf_listing;
    opaque = leaf_listing;
    realizations = leaf_listing;
    enclosing = leaf_listing;
    list = list_items;
    map = map_items;
    option = option_items;
    structure = field_items;
  };
  variant_children = parent: child_listings.${parent.type.variant} parent;
  children = parent: if conformity parent then variant_children parent else [ ];
  default_items =
    parent:
    let
      inherit (parent.type) fields;
      default_presence =
        name: !(hasAttr name parent.value) && hasAttr "default" fields.${name};
      default_item =
        name:
        child parent (
          parent.path ++ [ name ]
        ) fields.${name}.type fields.${name}.default;
      default_names = filter default_presence (attrNames fields);
    in
    map default_item default_names;
  structure_presence =
    subject: subject.type.variant == "structure" && conformity subject;
  filled_children =
    parent:
    let
      structure_defaults =
        if structure_presence parent then default_items parent else [ ];
    in
    children parent ++ structure_defaults;
  path_name =
    walked_item:
    let
      inherit (walked_item) path;
    in
    elemAt path (length path - 1);
  child_names = parent: map path_name (children parent);
  filled_child_names = parent: map path_name (filled_children parent);
  structure_errors =
    parent:
    let
      inherit (parent.type) fields name;
      unknown_presence = field_name: !(hasAttr field_name fields);
      stated_field = field_name: hasAttr field_name parent.value;
      default_presence = field_name: hasAttr "default" fields.${field_name};
      missing_presence =
        field_name: !(stated_field field_name || default_presence field_name);
      unknown_error =
        field_name:
        error.excess.field {
          path = parent.path ++ [ field_name ];
          structure_name = name;
        };
      missing_error =
        field_name:
        error.absence.field {
          path = parent.path ++ [ field_name ];
          structure_name = name;
        };
      unknown_names = filter unknown_presence (attrNames parent.value);
      missing_names = filter missing_presence (attrNames fields);
    in
    map unknown_error unknown_names ++ map missing_error missing_names;
  item_errors =
    parent:
    if !(conformity parent) then
      [
        (error.mismatch.type {
          inherit (parent) path;
          expectation = expectation parent.type;
          finding = finding parent.value;
        })
      ]
    else if parent.type.variant == "structure" then
      structure_errors parent
    else
      [ ];
  walk =
    listing:
    {
      type,
      value,
      path ? [ ],
    }:
    genericClosure {
      startSet = [
        (item {
          inherit path type value;
          depth = 0;
        })
      ];
      operator = listing;
    };
  items = walk children;
  filled_items = walk filled_children;
  walked_composition =
    listing: compositions: arguments:
    let
      walked_items = walk listing arguments;
      child_value = child_item: composition_table.${child_item.key};
      child_values = walked_item: map child_value (listing walked_item);
      composed_value =
        walked_item:
        let
          variant_composition = compositions.${walked_item.type.variant};
        in
        variant_composition walked_item (child_values walked_item);
      composition_table = table item_key composed_value walked_items;
      root_key = (head walked_items).key;
    in
    composition_table.${root_key};
  composition = walked_composition children;
  filled_composition = walked_composition filled_children;
  subject_errors =
    subject:
    let
      declared_errors =
        specification:
        specification.errors {
          inherit (subject) type value path;
        };
    in
    concatMap declared_errors subject.type.specifications;
  specification_errors =
    arguments:
    let
      structure_subjects = filter structure_presence (items arguments);
    in
    concatMap subject_errors structure_subjects;
in
{
  text = {
    variant = "text";
  };
  integer = {
    variant = "integer";
  };
  boolean = {
    variant = "boolean";
  };
  file = {
    variant = "file";
  };
  derivation = {
    variant = "derivation";
  };
  opaque = {
    variant = "opaque";
  };
  realizations = channel: structure: {
    variant = "realizations";
    inherit channel structure;
  };
  entry = {
    variant = "entry";
  };
  selection = {
    variant = "selection";
  };
  port = {
    variant = "port";
  };
  list = element: {
    variant = "list";
    inherit element;
  };
  map = element: {
    variant = "map";
    inherit element;
  };
  required_map = element: {
    variant = "map";
    inherit element;
    required = true;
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
  collection = port: {
    variant = "collection";
    inherit port;
  };
  enclosing = port: {
    variant = "enclosing";
    inherit port;
  };
  inherit
    composition
    filled_composition
    finding
    attribute_set_presence
    member
    child_names
    filled_child_names
    items
    filled_items
    specification_errors
    ;
  errors = arguments: concatMap item_errors (items arguments);
}
