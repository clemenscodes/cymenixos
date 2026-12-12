{
  binding_presence,
  error,
  filling,
  identifier,
  key_text,
  marker,
  node_keys,
  overlay,
  port_presence,
  table,
  type,
}:
{
  tree,
  value,
  keys ? null,
}:
let
  inherit (builtins)
    all
    any
    attrNames
    attrValues
    concatMap
    elem
    elemAt
    filter
    foldl'
    genList
    genericClosure
    hasAttr
    head
    intersectAttrs
    isList
    isString
    length
    match
    toJSON
    ;
  inherit (type) attribute_set_presence member;
  path_node = path: tree.nodes.${identifier path};
  child_node =
    tree_node: name:
    let
      ancestor_path = tree_node.ancestors.${name} or null;
    in
    if ancestor_path == null then
      path_node (tree_node.path ++ [ name ])
    else
      path_node ancestor_path;
  recursion_presence = tree_node: name: hasAttr name tree_node.ancestors;
  configuration_value = path: foldl' member value path;
  tree_nodes = attrValues tree.nodes;
  node_ancestor_paths = tree_node: attrValues tree_node.ancestors;
  recursion_targets = concatMap node_ancestor_paths tree_nodes;
  port_nodes = filter port_presence tree_nodes;
  binding_nodes = filter binding_presence port_nodes;
  prefix_presence =
    prefix: path:
    let
      prefix_length = length prefix;
      path_prefix = genList (elemAt path) prefix_length;
    in
    length path >= prefix_length && path_prefix == prefix;
  strict_prefix_presence =
    prefix: path: prefix_presence prefix path && path != prefix;
  recursion_scope_presence =
    tree_node:
    let
      target_presence = target: prefix_presence target tree_node.path;
    in
    any target_presence recursion_targets;
  passage_positions =
    walk_item: tree_node:
    let
      inherit (walk_item) positions;
      position = {
        ${identifier tree_node.path} = length walk_item.entries;
      };
    in
    if recursion_scope_presence tree_node then positions // position else positions;
  marker_presence = name: tree_node: elem name (marker.names tree_node.port);
  marker_reach_presence =
    name: tree_node:
    let
      marked_presence =
        candidate:
        marker_presence name candidate && prefix_presence tree_node.path candidate.path;
    in
    any marked_presence port_nodes;
  bound_port_presence =
    tree_node:
    let
      bound_binding_presence =
        binding_node:
        let
          inherit (binding_node.port) binding;
        in
        strict_prefix_presence binding.port.path tree_node.path
        && marker_presence binding.marker.name tree_node;
    in
    port_presence tree_node && any bound_binding_presence binding_nodes;
  start_restriction_presence = walk_item: walk_item.path == [ ] && keys != null;
  key_admission_presence = name: elem name keys;
  child_reach_presence =
    walk_item: name:
    marker_reach_presence walk_item.reach.marker_name (
      child_node walk_item.subtree_node name
    );
  allowed_children =
    walk_item:
    let
      inherit (walk_item.subtree_node) children;
      admitted_children = filter key_admission_presence children;
      started_children =
        if start_restriction_presence walk_item then admitted_children else children;
    in
    if walk_item.reach == null then
      started_children
    else
      filter (child_reach_presence walk_item) started_children;
  collection_port_presence =
    tree_node: tree_node.variant == "port" && tree_node.port.entry != null;
  start_item = {
    key = toJSON [ ];
    kind = "block";
    tree_node = path_node [ ];
    subtree_node = path_node [ ];
    inherit value;
    path = [ ];
    entries = [ ];
    positions = { };
    collection_value = { };
    walk = "configuration";
    extent = "every_field";
    reach = null;
  };
  child_walk_item =
    walk_item: name:
    let
      tree_node = child_node walk_item.subtree_node name;
    in
    {
      key = toJSON (walk_item.path ++ [ name ]);
      kind = if collection_port_presence tree_node then "collection" else "block";
      inherit tree_node;
      subtree_node = tree_node;
      value = walk_item.value.${name};
      path = walk_item.path ++ [ name ];
      inherit (walk_item)
        entries
        walk
        extent
        reach
        ;
      positions = passage_positions walk_item tree_node;
      collection_value = { };
    };
  stated_entry_names =
    tree_node: collection_value:
    let
      collection_names = attrNames tree_node.port.collection.fields;
      reserved_names = collection_names ++ node_keys;
      entry_presence = name: !(elem name reserved_names);
    in
    filter entry_presence (attrNames collection_value);
  entry_names =
    walk_item:
    let
      inherit (walk_item) tree_node;
    in
    stated_entry_names tree_node walk_item.value;
  entry_record = tree_node: name: {
    identifier = identifier tree_node.path;
    inherit (tree_node.port) entry;
    inherit name;
  };
  binding_reach = tree_node: {
    marker_name = tree_node.port.binding.marker.name;
    entry_key = tree_node.key;
  };
  entry_walk_item =
    walk_item: name:
    let
      inherit (walk_item) tree_node;
      inherit (tree_node.port) binding;
      binding_entry = binding_presence tree_node;
      bound_node = path_node binding.port.path;
      entry_reach = binding_reach tree_node;
    in
    {
      key = toJSON (walk_item.path ++ [ name ]);
      kind = "block";
      inherit (walk_item) tree_node walk positions;
      subtree_node = if binding_entry then bound_node else tree_node;
      value = walk_item.value.${name};
      path = walk_item.path ++ [ name ];
      entries = walk_item.entries ++ [ (entry_record tree_node name) ];
      collection_value = walk_item.value;
      extent = if binding_entry then "stated_fields" else walk_item.extent;
      reach = if binding_entry then entry_reach else walk_item.reach;
    };
  stated_children =
    walk_item:
    let
      stated_name = name: hasAttr name walk_item.value;
    in
    filter stated_name (allowed_children walk_item);
  walk_children =
    walk_item:
    if !(attribute_set_presence walk_item.value) then
      [ ]
    else if walk_item.kind == "collection" then
      map (entry_walk_item walk_item) (entry_names walk_item)
    else
      map (child_walk_item walk_item) (stated_children walk_item);
  walk_items = genericClosure {
    startSet = [ start_item ];
    operator = walk_children;
  };
  root_admission = tree_node: keys == null || elem (head tree_node.path) keys;
  admitted_binding_nodes = filter root_admission binding_nodes;
  admitted_names =
    port:
    let
      inherit (port) admission;
      setting_path = admission.port.path ++ [ admission.setting ];
      setting_value = configuration_value setting_path;
      setting_presence = attribute_set_presence setting_value;
    in
    if setting_presence then attrNames setting_value else [ ];
  binding_entry_names =
    binding_node:
    let
      inherit (binding_node) port;
      binding_value = configuration_value binding_node.path;
      stated_names =
        if attribute_set_presence binding_value then
          stated_entry_names binding_node binding_value
        else
          [ ];
    in
    if port.admission == null then stated_names else admitted_names port;
  binding_start =
    binding_node: bound_node: bound_name: binding_name:
    let
      bound_collection = configuration_value bound_node.path;
      binding_path = binding_node.path ++ [ binding_name ];
      binding_value = configuration_value binding_path;
      overlay_value = if binding_value == null then { } else binding_value;
      path = binding_path ++ bound_node.path ++ [ bound_name ];
    in
    {
      key = toJSON path;
      kind = "block";
      tree_node = bound_node;
      subtree_node = bound_node;
      value = overlay {
        base = bound_collection.${bound_name};
        value = overlay_value;
      };
      inherit path;
      entries = [
        (entry_record bound_node bound_name)
        (entry_record binding_node binding_name)
      ];
      positions = { };
      collection_value = bound_collection;
      walk = "binding";
      extent = "every_field";
      reach = binding_reach binding_node;
    };
  binding_starts =
    binding_node:
    let
      bound_node = path_node binding_node.port.binding.port.path;
      bound_collection = configuration_value bound_node.path;
      bound_names =
        if attribute_set_presence bound_collection then
          stated_entry_names bound_node bound_collection
        else
          [ ];
      name_starts =
        bound_name:
        map (binding_start binding_node bound_node bound_name) (
          binding_entry_names binding_node
        );
    in
    concatMap name_starts bound_names;
  binding_start_items = concatMap binding_starts admitted_binding_nodes;
  binding_items = genericClosure {
    startSet = binding_start_items;
    operator = walk_children;
  };
  port_node_presence =
    walk_item:
    let
      inherit (walk_item) kind tree_node;
    in
    kind == "block" && tree_node.variant == "port";
  node_setting_names =
    walk_item:
    if port_node_presence walk_item then
      attrNames walk_item.tree_node.port.settings.fields ++ node_keys
    else
      [ ];
  block_names =
    walk_item: allowed_children walk_item ++ node_setting_names walk_item;
  shape_errors = walk_item: [
    (error.mismatch.type {
      inherit (walk_item) path;
      expectation = "a set of keys";
      finding = type.finding walk_item.value;
    })
  ];
  key_exclusion_presence =
    walk_item: name:
    start_restriction_presence walk_item
    && elem name walk_item.tree_node.children
    && !(elem name keys);
  marker_absence_presence =
    walk_item: name:
    walk_item.reach != null && elem name walk_item.subtree_node.children;
  key_errors =
    walk_item:
    let
      stated_names = attrNames walk_item.value;
      exclusion_presence = key_exclusion_presence walk_item;
      unreached_presence = marker_absence_presence walk_item;
      declaration_absence =
        name:
        !(
          elem name (block_names walk_item)
          || exclusion_presence name
          || unreached_presence name
        );
      unreached_absence =
        name: !(elem name (block_names walk_item)) && unreached_presence name;
      exclusion_error =
        name:
        error.key_exclusion {
          path = walk_item.path ++ [ name ];
          inherit keys;
        };
      marker_error =
        name:
        error.absence.marker {
          path = walk_item.path ++ [ name ];
          inherit (child_node walk_item.subtree_node name) key;
          inherit (walk_item.reach) entry_key marker_name;
        };
      key_error =
        name:
        error.absence.key {
          path = walk_item.path ++ [ name ];
          inherit (walk_item.tree_node) key;
        };
      excluded_names = filter exclusion_presence stated_names;
      unreached_names = filter unreached_absence stated_names;
      undeclared_names = filter declaration_absence stated_names;
    in
    map exclusion_error excluded_names
    ++ map marker_error unreached_names
    ++ map key_error undeclared_names;
  presence_errors =
    walk_item:
    let
      port_requirement_presence =
        name:
        let
          inherit (walk_item) subtree_node;
          child = child_node subtree_node name;
          requirement_presence = child.port.presence.name == "requirement";
        in
        child.variant == "port"
        && requirement_presence
        && !(recursion_presence subtree_node name);
      missing_names = filter missing_node_presence (allowed_children walk_item);
      missing_node_presence =
        name: !(hasAttr name walk_item.value) && port_requirement_presence name;
      presence_error =
        name:
        error.absence.node {
          path = walk_item.path ++ [ name ];
          inherit (child_node walk_item.subtree_node name) key;
        };
    in
    if walk_item.extent == "stated_fields" then
      [ ]
    else
      map presence_error missing_names;
  settings_value = structure: intersectAttrs structure.fields;
  field_absence_difference = field_error: field_error.variant != "field_absence";
  structure_errors =
    extent: structure: value: path:
    let
      arguments = {
        type = structure;
        inherit value path;
      };
      type_errors = type.errors arguments;
      specification_errors = type.specification_errors arguments;
    in
    if extent == "stated_fields" then
      filter field_absence_difference type_errors
    else if type_errors == [ ] then
      specification_errors
    else
      type_errors;
  list_port_presence = tree_node: tree_node.port.adapters.name == "list";
  name_list_presence = value: isList value && all isString value;
  stated_selection_names =
    walk_item:
    let
      selection = walk_item.value.adapter or null;
    in
    if isString selection then
      [ selection ]
    else if name_list_presence selection then
      selection
    else
      [ ];
  selection_names =
    walk_item:
    let
      known_presence = name: hasAttr name walk_item.tree_node.adapters;
    in
    filter known_presence (stated_selection_names walk_item);
  list_selection_errors =
    walk_item:
    let
      inherit (walk_item.tree_node) adapters key;
      selection = walk_item.value.adapter or null;
      path = walk_item.path ++ [ "adapter" ];
      indices = genList table.identity (length selection);
      name_errors =
        index:
        let
          adapter_name = elemAt selection index;
          preceding_names = genList (elemAt selection) index;
        in
        if !(hasAttr adapter_name adapters) then
          [
            (error.absence.adapter {
              path = path ++ [ index ];
              inherit key adapter_name;
            })
          ]
        else if elem adapter_name preceding_names then
          [
            (error.collision.selection {
              path = path ++ [ index ];
              inherit key adapter_name;
            })
          ]
        else
          [ ];
    in
    if selection == null then
      [ ]
    else if !(name_list_presence selection) then
      [
        (error.mismatch.type {
          inherit path;
          expectation = "a list of names of adapters";
          finding = type.finding selection;
        })
      ]
    else
      concatMap name_errors indices;
  typed_name_items =
    variant: walk_item: structure:
    let
      arguments = {
        type = structure;
        value = settings_value structure walk_item.value;
        inherit (walk_item) path;
      };
      walked_items =
        if walk_item.extent == "stated_fields" then
          type.items arguments
        else
          type.filled_items arguments;
      name_presence =
        walked_item: walked_item.type.variant == variant && isString walked_item.value;
    in
    filter name_presence walked_items;
  selection_field_errors =
    walk_item:
    let
      inherit (walk_item.tree_node) port key;
      names = selection_names walk_item;
      unselected_presence = walked_item: !(elem walked_item.value names);
      selection_items = typed_name_items "selection" walk_item port.settings;
      absence_error =
        walked_item:
        error.absence.selection {
          inherit (walked_item) path;
          inherit key;
          adapter_name = walked_item.value;
        };
    in
    map absence_error (filter unselected_presence selection_items);
  required_selection_presence =
    walk_item:
    walk_item.tree_node.port.adapters.name == "required"
    && walk_item.extent == "every_field";
  selection_errors =
    walk_item:
    let
      inherit (walk_item.tree_node) adapters key;
      selection = walk_item.value.adapter or null;
      path = walk_item.path ++ [ "adapter" ];
    in
    if list_port_presence walk_item.tree_node then
      list_selection_errors walk_item
    else if selection == null && required_selection_presence walk_item then
      [ (error.absence.adapter_selection { inherit path key; }) ]
    else if selection == null then
      [ ]
    else if !(isString selection) then
      [
        (error.mismatch.type {
          inherit path;
          expectation = "the name of an adapter";
          finding = type.finding selection;
        })
      ]
    else if !(hasAttr selection adapters) then
      [
        (error.absence.adapter {
          inherit path key;
          adapter_name = selection;
        })
      ]
    else
      [ ];
  adapter_settings_errors =
    walk_item: adapter_name:
    let
      inherit (walk_item.tree_node) adapters key;
      stated_adapters = walk_item.value.adapters or { };
      adapter_value = stated_adapters.${adapter_name} or { };
      path = walk_item.path ++ [
        "adapters"
        adapter_name
      ];
      adapter_structure = adapters.${adapter_name}.settings;
    in
    if hasAttr adapter_name adapters then
      structure_errors walk_item.extent adapter_structure adapter_value path
    else
      [ (error.absence.adapter { inherit path key adapter_name; }) ];
  checked_adapter_names =
    walk_item:
    let
      stated_names = attrNames (walk_item.value.adapters or { });
      unstated_presence = name: !(elem name stated_names);
    in
    stated_names ++ filter unstated_presence (selection_names walk_item);
  adapters_errors =
    walk_item:
    let
      stated_adapters = walk_item.value.adapters or { };
      adapter_names = checked_adapter_names walk_item;
    in
    if attribute_set_presence stated_adapters then
      concatMap (adapter_settings_errors walk_item) adapter_names
    else
      [
        (error.mismatch.type {
          path = walk_item.path ++ [ "adapters" ];
          expectation = "the settings of adapters by their names";
          finding = type.finding stated_adapters;
        })
      ];
  node_errors =
    walk_item:
    let
      inherit (walk_item.tree_node) port;
      node_value = settings_value port.settings walk_item.value;
    in
    structure_errors walk_item.extent port.settings node_value walk_item.path
    ++ selection_errors walk_item
    ++ selection_field_errors walk_item
    ++ adapters_errors walk_item;
  entry_absence_errors =
    walk_item:
    let
      inherit (walk_item.tree_node) port key;
      names = entry_names walk_item;
      unknown_entry_presence = walked_item: !(elem walked_item.value names);
      entry_items = typed_name_items "entry" walk_item port.collection;
      absence_error =
        walked_item:
        error.absence.entry {
          inherit (walked_item) path;
          inherit key;
          entry_name = walked_item.value;
        };
    in
    map absence_error (filter unknown_entry_presence entry_items);
  separator_presence = name: match ".*[.].*" name != null;
  entry_name_error =
    path: key: entry_name:
    error.mismatch.entry_name {
      path = path ++ [ entry_name ];
      inherit key entry_name;
    };
  entry_name_errors =
    walk_item:
    let
      inherit (walk_item.tree_node) key;
      separated_names = filter separator_presence (entry_names walk_item);
    in
    map (entry_name_error walk_item.path key) separated_names;
  admitted_name_errors =
    binding_node:
    let
      inherit (binding_node) port key;
      inherit (port) admission;
      setting_path = admission.port.path ++ [ admission.setting ];
      separated_names = filter separator_presence (admitted_names port);
    in
    if admission == null then
      [ ]
    else
      map (entry_name_error setting_path key) separated_names;
  admission_errors =
    walk_item:
    let
      inherit (walk_item.tree_node) port key;
      inherit (port) admission;
      names = admitted_names port;
      admission_absence = name: !(elem name names);
      admission_key = "${admission.port.key}.${admission.setting}";
      admission_error =
        unadmitted_name:
        error.absence.admission {
          path = walk_item.path ++ [ unadmitted_name ];
          inherit key admission_key;
          entry_name = unadmitted_name;
        };
      unadmitted_names = filter admission_absence (entry_names walk_item);
    in
    if admission == null then [ ] else map admission_error unadmitted_names;
  entry_collision_errors =
    walk_item:
    let
      inherit (walk_item.tree_node) key;
      stated_name = name: hasAttr name walk_item.value;
      collision_error =
        entry_name:
        error.collision.entry {
          path = walk_item.path ++ [ entry_name ];
          inherit key entry_name;
        };
    in
    map collision_error (filter stated_name node_keys);
  empty_collection_errors =
    walk_item:
    let
      inherit (walk_item.tree_node) port key;
      requirement_presence = port.presence.name == "requirement";
      emptiness = entry_names walk_item == [ ] && requirement_presence;
    in
    if emptiness then
      [
        (error.absence.node {
          inherit (walk_item) path;
          inherit key;
        })
      ]
    else
      [ ];
  collection_errors =
    walk_item:
    let
      collection_structure = walk_item.tree_node.port.collection;
      stated_settings = settings_value collection_structure walk_item.value;
      inherit (walk_item) extent path;
      entry_errors =
        if extent == "stated_fields" then
          [ ]
        else
          entry_absence_errors walk_item ++ empty_collection_errors walk_item;
    in
    structure_errors extent collection_structure stated_settings path
    ++ entry_name_errors walk_item
    ++ entry_collision_errors walk_item
    ++ admission_errors walk_item
    ++ entry_errors;
  block_errors =
    walk_item:
    let
      stated_key_errors =
        if walk_item.walk == "binding" then [ ] else key_errors walk_item;
    in
    stated_key_errors
    ++ presence_errors walk_item
    ++ (if port_node_presence walk_item then node_errors walk_item else [ ]);
  item_errors =
    walk_item:
    if !(attribute_set_presence walk_item.value) then
      shape_errors walk_item
    else if walk_item.kind == "collection" then
      collection_errors walk_item
    else
      block_errors walk_item;
  filled_settings =
    structure: stated_value:
    filling {
      type = structure;
      value = settings_value structure stated_value;
    };
  entry_name_record =
    let
      innermost_names = record: entry: record // { ${entry.entry} = entry.name; };
    in
    foldl' innermost_names { };
  entry_step = entry: { inherit (entry) entry name; };
  instance_value =
    walk_item: adapter: path: entries:
    let
      inherit (walk_item.tree_node) port;
      stated_adapters = walk_item.value.adapters or { };
      adapter_value = stated_adapters.${adapter.name} or { };
      adapter_settings = filled_settings adapter.settings adapter_value;
    in
    {
      inherit path entries;
      text = key_text path;
      directory = identifier walk_item.tree_node.path;
      inherit port adapter;
      node = filled_settings port.settings walk_item.value;
      settings = if adapter == null then { } else adapter_settings;
      collection = filled_settings port.collection walk_item.collection_value;
      entry_names = entry_name_record entries;
      entry_path = map entry_step entries;
      inherit (walk_item) positions;
    };
  selection_record = walk_item: adapter_name: {
    identifier = identifier walk_item.tree_node.path;
    entry = "adapter";
    name = adapter_name;
  };
  selected_instance =
    walk_item: adapter_name:
    let
      path = walk_item.path ++ [
        "adapters"
        adapter_name
      ];
      entries = walk_item.entries ++ [ (selection_record walk_item adapter_name) ];
      adapter = walk_item.tree_node.adapters.${adapter_name};
    in
    instance_value walk_item adapter path entries;
  instances_value =
    walk_item:
    let
      inherit (walk_item.tree_node) adapters;
      selection = walk_item.value.adapter or null;
      known_selection_presence = isString selection && hasAttr selection adapters;
      adapter = if known_selection_presence then adapters.${selection} else null;
      single_instance =
        instance_value walk_item adapter walk_item.path
          walk_item.entries;
    in
    if list_port_presence walk_item.tree_node then
      map (selected_instance walk_item) (selection_names walk_item)
    else
      [ single_instance ];
  collection =
    walk_item:
    let
      collection_structure = walk_item.tree_node.port.collection;
    in
    {
      inherit (walk_item) path entries positions;
      directory = identifier walk_item.tree_node.path;
      settings = filled_settings collection_structure walk_item.value;
      names = entry_names walk_item;
    };
  realization_presence =
    walk_item:
    let
      bound_presence = bound_port_presence walk_item.tree_node;
      configuration_presence = walk_item.extent == "every_field" && !bound_presence;
    in
    if walk_item.walk == "binding" then bound_presence else configuration_presence;
  instance_presence =
    walk_item: port_node_presence walk_item && realization_presence walk_item;
  collection_presence =
    walk_item:
    let
      set_presence = attribute_set_presence walk_item.value;
    in
    walk_item.kind == "collection"
    && set_presence
    && realization_presence walk_item;
  binding_record = walk_item: {
    inherit (walk_item) path;
    entry_names = entry_name_record walk_item.entries;
  };
  realized_items = walk_items ++ binding_items;
  configuration_errors =
    concatMap item_errors walk_items
    ++ concatMap admitted_name_errors admitted_binding_nodes;
  binding_errors = concatMap item_errors binding_items;
in
{
  errors =
    let
      configuration_presence = configuration_errors != [ ];
    in
    if configuration_presence then configuration_errors else binding_errors;
  instances = concatMap instances_value (filter instance_presence realized_items);
  collections = map collection (filter collection_presence realized_items);
  bindings = map binding_record binding_start_items;
}
