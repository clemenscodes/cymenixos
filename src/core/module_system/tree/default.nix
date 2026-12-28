{
  cardinality,
  dependency,
  error,
  port,
  table,
}:
let
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    elem
    elemAt
    filter
    genList
    genericClosure
    isAttrs
    length
    removeAttrs
    ;
  inherit (table) identity item_key;
  identifier = concatStringsSep "/";
  port_presence = node: node.variant == "port";
  binding_presence = node: node.port.binding != null;
  key_text = concatStringsSep ".";
  node_keys = [
    "adapter"
    "adapters"
  ];
  view_names = [
    "key"
    "path"
  ];
  port_names = attrNames (port {
    adapters = cardinality.optional;
    adapter_cost = null;
  });
  record_names = port_names ++ view_names;
  key_variants = [
    "port"
    "scope"
  ];
  child_variants = key_variants ++ [ "recursion" ];
  declaration_kinds = [
    "port"
    "adapter"
    "recursion"
    "family"
  ];
  ancestor_presence =
    ancestor_path: path:
    let
      ancestor_length = length ancestor_path;
      path_prefix = genList (elemAt path) ancestor_length;
    in
    length path >= ancestor_length && path_prefix == ancestor_path;
  tree_value =
    root:
    let
      declaration_variant =
        declaration:
        let
          kind = declaration.module_system_variant or null;
          kind_presence = isAttrs declaration && elem kind declaration_kinds;
        in
        if declaration == null then
          "scope"
        else if kind_presence then
          kind
        else
          "unrecognized_declaration";
      root_item = {
        key = "";
        path = [ ];
        name = "";
        segments = [ ];
        entries = [ ];
        directory = root;
        variant = "scope";
        parent_path = null;
        parent_variant = null;
      };
      child_item =
        parent: name:
        let
          directory = parent.directory.children.${name};
          variant = declaration_variant declaration;
          inherit (directory) declaration;
          entry = if variant == "port" then declaration.entry else null;
          path = parent.path ++ [ name ];
          placeholders = if entry == null then [ ] else [ "(${entry})" ];
          own_entries =
            if entry == null then
              [ ]
            else
              [
                {
                  identifier = identifier path;
                  placeholder = entry;
                }
              ];
        in
        {
          key = identifier path;
          inherit
            path
            name
            directory
            variant
            ;
          parent_path = parent.path;
          parent_variant = parent.variant;
          segments = parent.segments ++ [ name ] ++ placeholders;
          entries = parent.entries ++ own_entries;
        };
      walked_children =
        parent:
        let
          child_names = attrNames parent.directory.children;
        in
        if elem parent.variant key_variants then
          map (child_item parent) child_names
        else
          [ ];
      items = genericClosure {
        startSet = [ root_item ];
        operator = walked_children;
      };
      item_table = table item_key identity items;
      child_identifier = item: name: identifier (item.path ++ [ name ]);
      named_child = item: name: item_table.${child_identifier item name};
      variant_children =
        variants: item:
        let
          membership = name: elem (named_child item name).variant variants;
        in
        filter membership (attrNames item.directory.children);
      key_children = variant_children key_variants;
      node_children = variant_children child_variants;
      recursion_children = variant_children [ "recursion" ];
      adapter_children = variant_children [ "adapter" ];
      key_presence = item: elem item.variant key_variants;
      key_items = filter key_presence items;
      child_views =
        item:
        let
          child_view = name: views.${child_identifier item name};
        in
        table identity child_view (key_children item);
      port_view =
        item:
        item.directory.declaration
        // {
          key = key_text item.segments;
          inherit (item) path;
        }
        // child_views item;
      view = item: if port_presence item then port_view item else child_views item;
      views = table item_key view key_items;
      adapter_declarations =
        item:
        let
          inherit (item.directory) children;
          adapter_declaration =
            name:
            children.${name}.declaration // { inherit (children.${name}) description; };
        in
        table identity adapter_declaration (adapter_children item);
      ancestor_paths =
        item:
        let
          ancestor_path = name: item.directory.children.${name}.declaration.port.path;
        in
        table identity ancestor_path (recursion_children item);
      node = item: {
        inherit (item)
          path
          segments
          entries
          variant
          ;
        key = key_text item.segments;
        children = node_children item;
        ancestors = ancestor_paths item;
        port = if item.variant == "port" then views.${item.key} else null;
        adapters = adapter_declarations item;
        inherit (item.directory) description;
      };
      nodes = table item_key node key_items;
      family_presence = item: item.variant == "family";
      family_declaration = item: item.directory.declaration;
      families = table item_key family_declaration (filter family_presence items);
      parent_item = item: item_table.${identifier item.parent_path};
      parent_port = item: (parent_item item).directory.declaration;
      parent_key = item: key_text (parent_item item).segments;
      misplacement =
        item:
        let
          inherit (item.directory) declaration;
          port_difference = (declaration.port.path or null) != item.parent_path;
        in
        item.parent_variant != "port" || port_difference;
      name_difference = item: item.directory.declaration.name != item.name;
      recursion_misplacement =
        item:
        let
          inherit (item.directory.declaration) port;
          port_variant_presence = (port.module_system_variant or null) == "port";
        in
        !port_variant_presence || !(ancestor_presence port.path item.parent_path);
      location_errors =
        item:
        let
          inherit (item.directory) declaration;
          adapter_presence = item.variant == "adapter";
          recursion_presence = item.variant == "recursion";
        in
        if item.variant == "unrecognized_declaration" then
          [ (error.mismatch.declaration { directory = item.path; }) ]
        else if recursion_presence && recursion_misplacement item then
          [
            (error.recursion_location {
              directory = item.path;
              key = declaration.port.key or "without a key";
            })
          ]
        else if adapter_presence && misplacement item then
          [
            (error.adapter_location {
              directory = item.path;
              key = declaration.port.key or "without a key";
            })
          ]
        else if adapter_presence && name_difference item then
          [
            (error.mismatch.name {
              directory = item.path;
              adapter_name = declaration.name;
            })
          ]
        else
          [ ];
      reserved_names =
        item:
        let
          setting_names = attrNames (parent_port item).settings.fields;
        in
        record_names ++ node_keys ++ setting_names;
      collision_presence =
        item:
        let
          port_key_presence =
            item.parent_variant == "port" && elem item.variant child_variants;
        in
        port_key_presence && elem item.name (reserved_names item);
      collision_errors =
        item:
        if collision_presence item then
          [
            (error.collision.name {
              directory = item.path;
              key = parent_key item;
            })
          ]
        else
          [ ];
      collection_absence =
        item:
        let
          inherit (item.directory) declaration;
        in
        item.variant == "port"
        && declaration.entry == null
        && declaration.collection.fields != { };
      collection_errors =
        item:
        if collection_absence item then
          [ (error.absence.collection { directory = item.path; }) ]
        else
          [ ];
      location_shape_presence =
        dependency:
        let
          inherit (dependency) variant;
          container_presence = elem variant [
            "option"
            "list"
            "map"
          ];
          option_collection_presence =
            variant == "option" && dependency.element.variant == "collection";
          element_shape_presence =
            container_presence && dependency.element.variant == "adapter";
        in
        elem variant [
          "adapter"
          "realizations"
          "collection"
          "enclosing"
        ]
        || element_shape_presence
        || option_collection_presence;
      own_dependencies =
        item:
        let
          inherit (item.directory.declaration) dependencies;
          parent_names = attrNames (parent_port item).dependencies;
        in
        if item.variant == "port" then
          dependencies
        else
          removeAttrs dependencies parent_names;
      declaration_presence =
        item:
        let
          adapter_location_presence =
            item.variant == "adapter" && item.parent_variant == "port";
        in
        item.variant == "port" || adapter_location_presence;
      shape_errors =
        item:
        let
          shape_absence = location: !(location_shape_presence location.type);
          shape_error =
            location:
            error.dependency_shape {
              directory = item.path;
              dependency_name = location.name;
            };
          locations = dependency.locations (own_dependencies item);
          misshapen_locations = filter shape_absence locations;
          misshapen_errors = map shape_error misshapen_locations;
        in
        if declaration_presence item then misshapen_errors else [ ];
      declaration_errors =
        item:
        if item.variant == "adapter" then
          item.directory.declaration.declaration_errors
        else
          [ ];
      item_errors =
        item:
        location_errors item
        ++ collision_errors item
        ++ collection_errors item
        ++ shape_errors item
        ++ declaration_errors item;
    in
    {
      ports = views."";
      inherit families nodes;
      errors = concatMap item_errors items;
    };
  walk = import ./walk {
    inherit error identifier table;
    tree = tree_value;
  };
in
{
  __functor = _: tree_value;
  inherit
    walk
    identifier
    node_keys
    key_text
    port_presence
    binding_presence
    ;
}
