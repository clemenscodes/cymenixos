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
  key_location = key: if key == "" then "at its root" else "below ${key}";
  descriptions = {
    type_mismatch =
      error:
      let
        inherit (error) expectation finding;
      in
      "${place error}: expected ${expectation}, found ${finding}";
    field_excess =
      error:
      let
        inherit (error) structure_name;
      in
      "${place error}: the structure ${structure_name} has no such field";
    field_absence =
      error:
      let
        inherit (error) structure_name;
      in
      "${place error}: the field is missing, "
      + "and the structure ${structure_name} states no default for it";
    field_collision =
      error:
      let
        inherit (error) structure_name field_name;
      in
      "the structure ${structure_name} receives the field ${field_name} twice";
    key_absence =
      error:
      "${place error}: the tree declares no such key " + key_location error.key;
    key_exclusion =
      error:
      "${place error}: the start of the configuration admits "
      + "the keys ${name_listing error.keys} alone";
    node_absence =
      error:
      "${place error}: the port ${error.key} is required, "
      + "and the configuration states no node of it";
    adapter_absence =
      error:
      let
        inherit (error) key adapter_name;
      in
      "${place error}: the port ${key} has no adapter ${adapter_name}";
    entry_collision =
      error:
      let
        inherit (error) key entry_name;
      in
      "${place error}: an entry of the port ${key} "
      + "cannot be named ${entry_name}, "
      + "the name of a key of its node";
    entry_absence =
      error:
      let
        inherit (error) key entry_name;
      in
      "${place error}: the collection of the port ${key} "
      + "has no entry ${entry_name}";
    admission_absence =
      error:
      let
        inherit (error) key entry_name admission_key;
      in
      "${place error}: the port ${key} admits only the entries "
      + "that ${admission_key} names, and it names no ${entry_name}";
    marker_absence =
      error:
      let
        inherit (error) key entry_key marker_name;
      in
      "${place error}: an entry of ${entry_key} states only ports "
      + "with the marker ${marker_name}, and ${key} contains none";
    adapter_placement =
      error:
      "${directory error}: an adapter lives directly beneath its port, "
      + "and this one names the port ${error.key}";
    name_mismatch =
      error:
      "${directory error}: the adapter is named ${error.adapter_name}, "
      + "and a configuration selects it by the name of its directory";
    declaration_mismatch =
      error:
      let
        location = directory error;
      in
      "${location}: the declaration is neither a port nor an adapter";
    declaration_collision =
      error:
      let
        location = directory error;
      in
      "${location}: two sources of the tree declare this directory";
    name_collision =
      error:
      let
        location = directory error;
      in
      "${location}: the name is a key of the node "
      + "of its port ${error.key} already";
    collection_absence =
      error:
      "${directory error}: the port states settings of a collection, "
      + "and it has no entry";
    dependency_shape =
      error:
      "${directory error}: the dependency ${error.dependency_name} "
      + "is no place of adapters, no collection and no reception";
    dependency_absence =
      error:
      let
        inherit (error) dependency_name key;
      in
      "${place error}: the dependency ${dependency_name} "
      + "needs a node of the port ${key} "
      + "with an adapter, and the configuration states none";
    dependency_excess =
      error:
      let
        inherit (error) dependency_name key count;
      in
      "${place error}: the dependency ${dependency_name} "
      + "takes no more than a single node "
      + "of the port ${key}, and the configuration states ${toString count}";
    receiver_absence =
      error:
      "${place error}: the adapter contributes to the port ${error.key}, "
      + "which is not among its receivers";
    reception_absence =
      error: "${place error}: the port ${error.key} receives no contributions";
    delivery_absence =
      error:
      "${place error}: the port ${error.key} loses no contribution, "
      + "and the configuration states no node of it that this one reaches";
    contribution_collision =
      error:
      let
        contributor_texts = map path_text error.contributors;
      in
      "${place error}: the contributors ${name_listing contributor_texts} "
      + "state it with different values";
    cycle =
      error:
      let
        paths = concatStringsSep " -> " (map path_text error.paths);
      in
      "the nodes at ${paths} depend on each other in a cycle";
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
