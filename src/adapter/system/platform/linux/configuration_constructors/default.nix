{ tree, error }:
let
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elem
    elemAt
    filter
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
    mapAttrs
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
  attribute_set =
    names: function:
    listToAttrs (
      map (name: {
        inherit name;
        value = function name;
      }) names
    );
  empty_node = {
    settings = { };
    children = { };
    errors = [ ];
    omission = false;
    base_entry = null;
  };
  included_children =
    node:
    removeAttrs node.children (
      filter (name: node.children.${name}.omission) (attrNames node.children)
    );
  node_configuration =
    node:
    node.settings // mapAttrs (_: node_configuration) (included_children node);
  node_errors =
    node:
    node.errors ++ concatMap node_errors (attrValues (included_children node));
  silenced_node =
    node:
    node
    // {
      errors = [ ];
      children = mapAttrs (_: silenced_node) node.children;
    };
  overlaid_child =
    base: name: child:
    if base.children ? ${name} then
      overlaid_node base.children.${name} child
    else
      child;
  overlaid_node =
    base: own:
    if own.omission then
      own
    else
      own
      // {
        children =
          mapAttrs (_: silenced_node) base.children
          // mapAttrs (overlaid_child base) own.children;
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
      source_location = raw: if isPath raw then " (${toString raw})" else "";
      child_location =
        name: collection_level: member:
        let
          setting_names = attrNames (real_node name).port.collection.fields;
          children = filter (child: child_name child == member) (child_identifiers name);
          ancestor_path = (real_node name).ancestors.${member} or null;
        in
        if collection_level then
          if elem member setting_names then
            null
          else
            {
              identifier = name;
              entry_level = true;
            }
        else if ancestor_path != null then
          {
            identifier = identifier ancestor_path;
            entry_level = false;
          }
        else if children != [ ] then
          {
            identifier = head children;
            entry_level = false;
          }
        else
          null;
      base_cycle =
        entries: member:
        let
          walk =
            visited: current:
            let
              base = entries.${current}.base_entry;
              known = base != null && entries ? ${base} && !entries.${base}.omission;
            in
            if !known then
              null
            else if base == member then
              visited
              ++ [
                current
                base
              ]
            else if elem base visited then
              null
            else
              walk (visited ++ [ current ]) base;
        in
        walk [ ] member;
      based_entry =
        name: path: entries: member:
        let
          own = entries.${member};
          base = own.base_entry;
          base_path = path ++ [
            member
            "base_entry"
          ];
          cycle = base_cycle entries member;
          unknown = error.absence.entry {
            path = base_path;
            key = concatStringsSep "." (segments name);
            entry_name = base;
          };
          circle = error.cycle {
            paths = map (entry_name: path ++ [ entry_name ]) cycle;
          };
        in
        if base == null then
          own
        else if !(entries ? ${base}) || entries.${base}.omission then
          own // { errors = own.errors ++ [ unknown ]; }
        else if cycle != null then
          own // { errors = own.errors ++ [ circle ]; }
        else
          overlaid_node (based_entry name path entries base) own;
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
            finding = stated_text value + source_location raw;
          };
          resolution_keys = [
            "inclusion"
          ]
          ++ (if entry_level then [ "base_entry" ] else [ ]);
          stated = removeAttrs value.value resolution_keys;
          collection_level = name != "" && collection_presence name && !entry_level;
          location = child_location name collection_level;
          child_members = filter (member: location member != null) (attrNames stated);
          child_node =
            member:
            let
              child = location member;
            in
            resolved child.identifier child.entry_level (
              path ++ [ member ]
            ) stated.${member};
          own_children = attribute_set child_members child_node;
          children =
            if collection_level then
              mapAttrs (member: _: based_entry name path own_children member) own_children
            else
              own_children;
        in
        if !constructed then
          empty_node // { errors = [ mismatch ]; }
        else if (value.value.inclusion or true) == false then
          empty_node // { omission = true; }
        else
          empty_node
          // {
            settings = removeAttrs stated child_members;
            inherit children;
            base_entry = if entry_level then value.value.base_entry or null else null;
          };
      root_node = resolved "" false [ ] root;
    in
    {
      configuration = node_configuration root_node;
      errors = node_errors root_node;
    };
in
{
  inherit ports resolution;
}
