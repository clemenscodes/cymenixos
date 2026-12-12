let
  inherit (builtins)
    concatStringsSep
    elemAt
    foldl'
    genList
    hasAttr
    isInt
    length
    listToAttrs
    ;
  path_element =
    text: element:
    if isInt element then
      "${text}[${toString element}]"
    else if text == "" then
      element
    else
      "${text}.${element}";
  path_steps = path: foldl' path_element "" path;
  configuration_text = "the configuration";
  path_text = path: if path == [ ] then configuration_text else path_steps path;
  directory_text =
    path:
    if path == [ ] then
      "the root of the tree"
    else
      "src/${concatStringsSep "/" path}";
  place = error: path_text error.path;
  directory = error: directory_text error.directory;
  name_listing =
    names:
    let
      count = length names;
      leading_names = genList (elemAt names) (count - 1);
      leading_text = concatStringsSep ", " leading_names;
    in
    if count < 2 then
      concatStringsSep "" names
    else
      "${leading_text} and ${elemAt names (count - 1)}";
  key_location = key: if key == "" then "at the root" else "below ${key}";
  descriptions = {
    type_mismatch =
      error:
      let
        inherit (error) expectation finding;
      in
      "${place error}: expected ${expectation}, found ${finding}";
    field_excess =
      error: "${place error}: no field of structure ${error.structure_name}";
    field_absence =
      error:
      "${place error}: field missing, "
      + "structure ${error.structure_name} has no default";
    field_collision =
      error:
      let
        inherit (error) structure_name field_name;
      in
      "structure ${structure_name}: field ${field_name} stated twice";
    key_absence = error: "${place error}: no such key " + key_location error.key;
    key_exclusion =
      error:
      "${place error}: start of the configuration admits only "
      + name_listing error.keys;
    node_absence =
      error: "${place error}: port ${error.key} required, no node of it";
    adapter_absence =
      error:
      let
        inherit (error) key adapter_name;
      in
      "${place error}: port ${key} has no adapter ${adapter_name}";
    selection_absence =
      error:
      let
        inherit (error) key adapter_name;
      in
      "${place error}: port ${key} selects no adapter ${adapter_name}";
    adapter_selection_absence =
      error:
      "${place error}: port ${error.key} takes exactly one adapter, "
      + "node selects none";
    selection_collision =
      error:
      let
        inherit (error) key adapter_name;
      in
      "${place error}: port ${key} selects adapter ${adapter_name} twice";
    entry_name_mismatch =
      error:
      let
        inherit (error) key entry_name;
      in
      "${place error}: entry ${entry_name} of port ${key} "
      + "contains a dot, the separator of keys";
    entry_collision =
      error:
      let
        inherit (error) key entry_name;
      in
      "${place error}: entry ${entry_name} of port ${key} "
      + "collides with a key of its node";
    entry_absence =
      error:
      let
        inherit (error) key entry_name;
      in
      "${place error}: collection of port ${key} has no entry ${entry_name}";
    admission_absence =
      error:
      let
        inherit (error) key entry_name admission_key;
      in
      "${place error}: port ${key} admits only entries of ${admission_key}, "
      + "not ${entry_name}";
    marker_absence =
      error:
      let
        inherit (error) key entry_key marker_name;
      in
      "${place error}: no port with marker ${marker_name} in ${key}, "
      + "required by an entry of ${entry_key}";
    adapter_placement =
      error: "${directory error}: adapter not directly below its port ${error.key}";
    recursion_placement =
      error: "${directory error}: recursion to ${error.key}, no ancestor port";
    name_mismatch =
      error:
      "${directory error}: adapter named ${error.adapter_name}, "
      + "not after its directory";
    declaration_mismatch =
      error:
      let
        location = directory error;
      in
      "${location}: neither port, adapter nor recursion";
    declaration_collision =
      error:
      let
        location = directory error;
      in
      "${location}: declared by two sources";
    name_collision =
      error:
      let
        location = directory error;
      in
      "${location}: name already a key of the node of port ${error.key}";
    collection_absence =
      error: "${directory error}: settings of a collection, no entry";
    dependency_shape =
      error:
      "${directory error}: dependency ${error.dependency_name} "
      + "is no place of adapters, collection, reception or enclosing node";
    dependency_absence =
      error:
      let
        inherit (error) dependency_name key;
      in
      "${place error}: dependency ${dependency_name} "
      + "needs a node of port ${key} with an adapter";
    dependency_excess =
      error:
      let
        inherit (error) dependency_name key count;
      in
      "${place error}: dependency ${dependency_name} "
      + "takes one node of port ${key}, found ${toString count}";
    receiver_absence =
      error:
      "${place error}: contribution to port ${error.key}, "
      + "not a receiver of the adapter";
    reception_absence =
      error: "${place error}: port ${error.key} receives no contributions";
    delivery_absence =
      error:
      "${place error}: contribution lost, "
      + "no reachable node of port ${error.key}";
    contribution_collision =
      error:
      let
        contributor_texts = map path_text error.contributors;
      in
      "${place error}: different values from " + name_listing contributor_texts;
    cycle =
      error:
      let
        paths = concatStringsSep " -> " (map path_text error.paths);
      in
      "${paths}: cycle of dependencies";
  };
  error_field = arguments: name: {
    inherit name;
    value = arguments.${name};
  };
  prefixed_error =
    prefix: stated_error:
    let
      prefixed_path = path: prefix ++ path;
      path_presence = hasAttr "path" stated_error;
      paths_presence = hasAttr "paths" stated_error;
      path_part = if path_presence then { path = prefixed_own_path; } else { };
      prefixed_own_path = prefixed_path stated_error.path;
      paths_part =
        if paths_presence then
          { paths = map prefixed_path stated_error.paths; }
        else
          { };
    in
    stated_error // path_part // paths_part;
  error_value =
    variant: fields: arguments:
    { inherit variant; } // listToAttrs (map (error_field arguments) fields);
in
{
  absence = {
    key = error_value "key_absence" [
      "path"
      "key"
    ];
    node = error_value "node_absence" [
      "path"
      "key"
    ];
    adapter = error_value "adapter_absence" [
      "path"
      "key"
      "adapter_name"
    ];
    selection = error_value "selection_absence" [
      "path"
      "key"
      "adapter_name"
    ];
    adapter_selection = error_value "adapter_selection_absence" [
      "path"
      "key"
    ];
    entry = error_value "entry_absence" [
      "path"
      "key"
      "entry_name"
    ];
    admission = error_value "admission_absence" [
      "path"
      "key"
      "entry_name"
      "admission_key"
    ];
    marker = error_value "marker_absence" [
      "path"
      "key"
      "entry_key"
      "marker_name"
    ];
    collection = error_value "collection_absence" [ "directory" ];
    dependency = error_value "dependency_absence" [
      "path"
      "dependency_name"
      "key"
    ];
    receiver = error_value "receiver_absence" [
      "path"
      "key"
    ];
    reception = error_value "reception_absence" [
      "path"
      "key"
    ];
    delivery = error_value "delivery_absence" [
      "path"
      "key"
    ];
    field = error_value "field_absence" [
      "path"
      "structure_name"
    ];
  };
  collision = {
    field = error_value "field_collision" [
      "structure_name"
      "field_name"
    ];
    entry = error_value "entry_collision" [
      "path"
      "key"
      "entry_name"
    ];
    declaration = error_value "declaration_collision" [ "directory" ];
    contribution = error_value "contribution_collision" [
      "path"
      "contributors"
    ];
    name = error_value "name_collision" [
      "directory"
      "key"
    ];
    selection = error_value "selection_collision" [
      "path"
      "key"
      "adapter_name"
    ];
  };
  mismatch = {
    type = error_value "type_mismatch" [
      "path"
      "expectation"
      "finding"
    ];
    declaration = error_value "declaration_mismatch" [ "directory" ];
    name = error_value "name_mismatch" [
      "directory"
      "adapter_name"
    ];
    entry_name = error_value "entry_name_mismatch" [
      "path"
      "key"
      "entry_name"
    ];
  };
  excess = {
    field = error_value "field_excess" [
      "path"
      "structure_name"
    ];
    dependency = error_value "dependency_excess" [
      "path"
      "dependency_name"
      "key"
      "count"
    ];
  };
  key_exclusion = error_value "key_exclusion" [
    "path"
    "keys"
  ];
  adapter_placement = error_value "adapter_placement" [
    "directory"
    "key"
  ];
  recursion_placement = error_value "recursion_placement" [
    "directory"
    "key"
  ];
  dependency_shape = error_value "dependency_shape" [
    "directory"
    "dependency_name"
  ];
  cycle = error_value "cycle" [ "paths" ];
  inherit
    descriptions
    path_text
    directory_text
    prefixed_error
    error_value
    name_listing
    ;
  description = error: descriptions.${error.variant} error;
}
