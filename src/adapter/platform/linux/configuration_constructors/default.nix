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
  constructor_text =
    name:
    if name == "" then
      "cymenixos.lib.<system>.ports"
    else
      "cymenixos.lib.<system>.ports.${concatStringsSep "." (segments name)}";
  configuration_node = name: value: {
    configuration_kind = "port";
    identifier = name;
    inherit value;
  };
  constructor_level =
    name:
    let
      own = {
        __functor = _: configuration_node name;
      };
      child_entry = child: {
        name = child_name child;
        value = constructor_level child;
      };
    in
    own // listToAttrs (map child_entry (child_identifiers name));
  ports = constructor_level "";
  stated_text =
    value:
    if isAttrs value && value ? configuration_kind then
      constructor_text value.identifier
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
  nested_result =
    name: result:
    if result.omission or false then
      empty_result
    else
      result // { configuration.${name} = result.configuration; };
  omitted_result = empty_result // {
    omission = true;
  };
  resolution =
    arguments: root:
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
        name: entry_level: path: raw:
        let
          value = loaded raw;
          constructed =
            isAttrs value
            && value ? configuration_kind
            && value.configuration_kind == "port"
            && value.identifier == name;
          mismatch = error.mismatch.type {
            inherit path;
            expectation = constructor_text name;
            finding = stated_text value + location raw;
          };
          stated = removeAttrs value.value [ "inclusion" ];
          members = map (member_result name entry_level path stated) (attrNames stated);
        in
        if !constructed then
          empty_result // { errors = [ mismatch ]; }
        else if (value.value.inclusion or true) == false then
          omitted_result
        else
          combination members;
      member_result =
        name: entry_level: path: stated: member:
        let
          member_value = stated.${member};
          member_path = path ++ [ member ];
          setting_names = attrNames (real_node name).port.collection.fields;
          children = filter (child: child_name child == member) (child_identifiers name);
          ancestor_path = (real_node name).ancestors.${member} or null;
          plain = empty_result // {
            configuration.${member} = member_value;
          };
        in
        if name != "" && collection_presence name && !entry_level then
          if elem member setting_names then
            plain
          else
            nested_result member (resolved name true member_path member_value)
        else if ancestor_path != null then
          nested_result member (
            resolved (identifier ancestor_path) false member_path member_value
          )
        else if children != [ ] then
          nested_result member (resolved (head children) false member_path member_value)
        else
          plain;
    in
    resolved "" false [ ] root;
in
{
  inherit ports resolution;
}
