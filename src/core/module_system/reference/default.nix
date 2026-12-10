{ filling }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    elem
    elemAt
    filter
    foldl'
    genericClosure
    groupBy
    hasAttr
    isAttrs
    length
    lessThan
    map
    sort
    ;
  wrapper_variants = [
    "list"
    "map"
    "option"
  ];
  port_variants = [
    "adapter"
    "collection"
    "reception"
    "enclosing"
  ];
  chain_item = depth: stated_type: {
    key = depth;
    inherit depth;
    type = stated_type;
  };
  inner_items =
    item:
    if elem item.type.variant wrapper_variants then
      [ (chain_item (item.depth + 1) item.type.element) ]
    else
      [ ];
  depth_order = left: right: lessThan left.depth right.depth;
  type_chain =
    stated_type:
    let
      items = genericClosure {
        startSet = [ (chain_item 0 stated_type) ];
        operator = inner_items;
      };
    in
    map (item: item.type) (sort depth_order items);
  type_word =
    stated_type:
    let
      inherit (stated_type) variant;
    in
    if elem variant wrapper_variants then
      "${variant} of"
    else if variant == "enumeration" then
      "one of ${concatStringsSep ", " stated_type.names}"
    else if variant == "structure" then
      stated_type.name
    else if elem variant port_variants then
      "${variant} of ${stated_type.port.key}"
    else
      variant;
  type_text =
    stated_type: concatStringsSep " " (map type_word (type_chain stated_type));
  last_type =
    stated_type:
    let
      chain = type_chain stated_type;
    in
    elemAt chain (length chain - 1);
  dependency_key = stated_type: (last_type stated_type).port.key;
  value_step =
    value: name:
    if isAttrs value && hasAttr name value then
      { inner = value.${name}; }
    else
      null;
  presence_step =
    found: name: if found == null then null else value_step found.inner name;
  value_lookup = value: path: foldl' presence_step { inner = value; } path;
  field_item = parent_path: fields: name: {
    key = concatStringsSep "." (parent_path ++ [ name ]);
    path = parent_path ++ [ name ];
    field = fields.${name};
  };
  structure_presence = item: item.field.type.variant == "structure";
  field_children =
    item:
    if structure_presence item then
      map (field_item item.path item.field.type.fields) (
        attrNames item.field.type.fields
      )
    else
      [ ];
  key_order = left: right: lessThan left.key right.key;
  setting_records =
    settings:
    let
      defaults = filling {
        type = settings;
        value = { };
      };
      items = genericClosure {
        startSet = map (field_item [ ] settings.fields) (attrNames settings.fields);
        operator = field_children;
      };
      leaf_presence = item: !(structure_presence item);
      leaves = sort key_order (filter leaf_presence items);
      record =
        item:
        let
          found = value_lookup defaults item.path;
        in
        {
          inherit (item) path;
          type = type_text item.field.type;
          default = if found == null then null else found.inner;
          required = found == null;
        };
    in
    map record leaves;
  dependency_item = parent_path: values: name: {
    key = concatStringsSep "." (parent_path ++ [ name ]);
    path = parent_path ++ [ name ];
    value = values.${name};
  };
  type_presence = item: item.value ? variant;
  dependency_children =
    item:
    if type_presence item then
      [ ]
    else
      map (dependency_item item.path item.value) (attrNames item.value);
  dependency_keys =
    dependencies:
    let
      items = genericClosure {
        startSet = map (dependency_item [ ] dependencies) (attrNames dependencies);
        operator = dependency_children;
      };
      leaves = sort key_order (filter type_presence items);
      leaf_key = item: dependency_key item.value;
    in
    map leaf_key leaves;
  port_presence = node: node.variant == "port";
  adapter_record =
    node: name:
    let
      adapter = node.adapters.${name};
      receiver_key = receiver: receiver.key;
    in
    {
      inherit name;
      inherit (adapter) description;
      settings = setting_records adapter.settings;
      dependencies = dependency_keys adapter.dependencies;
      receivers = map receiver_key adapter.receivers;
    };
  node_record =
    node:
    let
      port_settings =
        if port_presence node then setting_records node.port.settings else [ ];
      collection_settings =
        if port_presence node then setting_records node.port.collection else [ ];
    in
    {
      inherit (node)
        key
        path
        variant
        description
        ;
      cardinality = if port_presence node then node.port.adapters.name else null;
      cost = if port_presence node then node.port.adapter_cost.name else null;
      settings = port_settings;
      collection = collection_settings;
      adapters = map (adapter_record node) (attrNames node.adapters);
    };
  root_absence = node: node.path != [ ];
  path_order =
    left: right:
    lessThan (concatStringsSep "/" left.path) (concatStringsSep "/" right.path);
  offer =
    tree:
    let
      nodes = filter root_absence (
        map (name: tree.nodes.${name}) (attrNames tree.nodes)
      );
    in
    map node_record (sort path_order nodes);
  origin_text =
    record: value:
    if !record.required && value == record.default then
      "default"
    else
      "configuration";
  value_record =
    owner: values: record:
    let
      found = value_lookup values record.path;
      value = if found == null then null else found.inner;
    in
    {
      inherit (record) path;
      inherit owner value;
      origin = origin_text record value;
    };
  instance_record =
    instance:
    let
      port_records = setting_records instance.port.settings;
      port_values = map (value_record "port" instance.node) port_records;
      adapter_values =
        if instance.adapter == null then
          [ ]
        else
          map (value_record "adapter" instance.settings) (
            setting_records instance.adapter.settings
          );
    in
    {
      inherit (instance) entry_names;
      adapter = if instance.adapter == null then null else instance.adapter.name;
      values = port_values ++ adapter_values;
    };
  machine =
    { tree, instances }:
    let
      port_key = instance: instance.port.key;
      groups = groupBy port_key instances;
      node_instances = node: map instance_record (groups.${node.key} or [ ]);
      described = node: node // { instances = node_instances node; };
    in
    map described (offer tree);
in
{
  inherit
    type_text
    setting_records
    offer
    machine
    ;
}
