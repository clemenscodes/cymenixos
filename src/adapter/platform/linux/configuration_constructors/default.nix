{ tree, error }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    elem
    elemAt
    filter
    foldl'
    genList
    groupBy
    hasAttr
    head
    isAttrs
    isFunction
    isPath
    isString
    length
    listToAttrs
    split
    stringLength
    substring
    ;
  inherit (tree) nodes;
  identifier = concatStringsSep "/";
  segments = name: filter isString (split "/" name);
  initial_segments = names: count: genList (elemAt names) count;
  declaration_presence =
    node: node.path != [ ] && (node.variant == "port" || node.variant == "scope");
  declared_identifiers = filter (name: declaration_presence nodes.${name}) (
    attrNames nodes
  );
  parent_identifier =
    name:
    let
      names = segments name;
    in
    identifier (initial_segments names (length names - 1));
  child_groups = groupBy parent_identifier declared_identifiers;
  child_name =
    name:
    let
      names = segments name;
    in
    elemAt names (length names - 1);
  binding_target =
    name:
    let
      node = nodes.${name} or null;
      binding =
        if node != null && node.variant == "port" then node.port.binding else null;
    in
    if binding == null then null else identifier binding.port.path;
  binding_prefix =
    name:
    let
      names = segments name;
      prefix = count: identifier (initial_segments names count);
      bound_counts = filter (count: binding_target (prefix count) != null) (
        genList (count: count + 1) (length names)
      );
    in
    if bound_counts == [ ] then null else prefix (head bound_counts);
  real_identifier =
    name:
    let
      prefix = binding_prefix name;
      rest = substring (stringLength prefix) (stringLength name) name;
    in
    if hasAttr name nodes || prefix == null then
      name
    else
      binding_target prefix + rest;
  child_identifiers =
    name:
    let
      target = binding_target name;
      real = real_identifier name;
      source = if target == null then real else target;
      children = child_groups.${source} or [ ];
      virtual_child =
        child: (if name == "" then "" else "${name}/") + child_name child;
    in
    if target == null && real == name then children else map virtual_child children;
  real_node = name: nodes.${real_identifier name};
  collection_presence =
    name:
    let
      node = real_node name;
    in
    node.variant == "port" && node.port.entry != null;
  node_kind = name: if collection_presence name then "collection" else "settings";
  constructor_text =
    kind: name:
    if kind == "machine" then
      "cymenixos.machine"
    else if kind == "collection" then
      "cymenixos.collections.${concatStringsSep "." (segments name)}"
    else
      "cymenixos.settings.${concatStringsSep "." (segments name)}";
  configuration_node = kind: name: value: {
    configuration_kind = kind;
    identifier = name;
    inherit value;
  };
  constructor_level =
    kind: callability: name:
    let
      own =
        if name != "" && callability name then
          { __functor = _: configuration_node kind name; }
        else
          { };
      child_entry = child: {
        name = child_name child;
        value = constructor_level kind callability child;
      };
    in
    own // listToAttrs (map child_entry (child_identifiers name));
  settings = constructor_level "settings" (_: true) "";
  collections = constructor_level "collection" collection_presence "";
  machine = configuration_node "machine" "";
  stated_text =
    value:
    let
      inherit (value) configuration_kind identifier;
      constructor = constructor_text configuration_kind identifier;
    in
    if isAttrs value && value ? configuration_kind then
      constructor
    else
      "a value without a constructor";
  empty_result = {
    configuration = { };
    errors = [ ];
  };
  combination =
    results:
    foldl' (merged: result: {
      configuration = merged.configuration // result.configuration;
      errors = merged.errors ++ result.errors;
    }) empty_result results;
  resolution =
    arguments:
    let
      loaded =
        raw:
        if isPath raw then
          let
            value = import raw;
          in
          if isFunction value then value arguments else value
        else
          raw;
      location = raw: if isPath raw then " (${toString raw})" else "";
      resolved =
        expectation: path: raw:
        let
          value = loaded raw;
          inherit (expectation) kind name;
          constructed =
            isAttrs value
            && value ? configuration_kind
            && value.configuration_kind == kind
            && value.identifier == name;
          mismatch = error.mismatch.type {
            inherit path;
            expectation = constructor_text kind name;
            finding = stated_text value + location raw;
          };
        in
        if constructed then
          converted value path
        else
          empty_result // { errors = [ mismatch ]; };
      child_result =
        node_name: path: value: name:
        let
          children = filter (child: child_name child == name) (
            child_identifiers node_name
          );
          child = head children;
          stated = value.${name};
          inner = resolved {
            kind = node_kind child;
            name = child;
          } (path ++ [ name ]) stated;
        in
        if children == [ ] then
          empty_result // { configuration.${name} = stated; }
        else
          inner;
      nested_result =
        name: result: result // { configuration.${name} = result.configuration; };
      entry_result =
        node_name: path: value: name:
        let
          setting_names = attrNames (real_node node_name).port.collection.fields;
          stated = value.${name};
          inner = resolved {
            kind = "settings";
            name = node_name;
          } (path ++ [ name ]) stated;
        in
        if elem name setting_names then
          empty_result // { configuration.${name} = stated; }
        else
          nested_result name inner;
      member_result =
        node: path: value: name:
        if node.configuration_kind == "collection" then
          entry_result node.identifier path value name
        else
          let
            children = filter (child: child_name child == name) (
              child_identifiers node.identifier
            );
          in
          if children == [ ] then
            child_result node.identifier path value name
          else
            nested_result name (child_result node.identifier path value name);
      converted =
        node: path:
        combination (map (member_result node path node.value) (attrNames node.value));
    in
    resolved {
      kind = "machine";
      name = "";
    } [ ];
in
{
  inherit
    settings
    collections
    machine
    resolution
    ;
}
