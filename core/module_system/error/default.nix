let
  path_text = path:
    if path == []
    then "the configuration"
    else
      builtins.foldl' (
        text: element:
          if builtins.isInt element
          then "${text}[${toString element}]"
          else if text == ""
          then element
          else "${text}.${element}"
      ) ""
      path;
  descriptions = {
    type_mismatch = error: "${path_text error.path}: expected ${error.expectation}, found ${error.finding}";
    unknown_field = error: "${path_text error.path}: the structure ${error.structure_name} has no such field";
    missing_field = error: "${path_text error.path}: the field is missing, and the structure ${error.structure_name} states no default for it";
    field_collision = error: "the structure ${error.structure_name} receives the field ${error.field_name} twice";
    structure_closure = error: "the structure ${error.structure_name} is closed, so no extension adds the field ${error.field_name}";
    default_absence = error: "the extension of the structure ${error.structure_name} adds the field ${error.field_name} without a default";
    port_mismatch = error: "${path_text error.path}: expected an adapter of the port ${error.expectation}, found an adapter of the port ${error.finding}";
    dependency_shape = error: "the dependency ${error.dependency_name} of the adapter ${error.adapter_name} of the port ${error.port_name} is no place of adapters";
    dependency_absence = error: "${path_text error.path}: the dependency ${error.dependency_name} needs an adapter of the port ${error.port_name}, and the configuration selects none";
    dependency_excess = error: "${path_text error.path}: the dependency ${error.dependency_name} takes no more than a single adapter of the port ${error.port_name}, and the configuration selects ${toString error.count}";
    receiver_absence = error: "${path_text error.path}: the adapter contributes to the port ${error.port_name}, which is not among its receivers";
    reception_absence = error: "${path_text error.path}: the port ${error.port_name} receives no contributions";
    cycle = error: "the adapters at ${builtins.concatStringsSep " -> " (map path_text error.paths)} depend on each other in a cycle";
    membership_absence = error: "${path_text error.path}: the value is not among the values of ${error.collection_name}";
  };
in {
  type_mismatch = {
    path,
    expectation,
    finding,
  }: {
    variant = "type_mismatch";
    inherit path expectation finding;
  };
  unknown_field = {
    path,
    structure_name,
  }: {
    variant = "unknown_field";
    inherit path structure_name;
  };
  missing_field = {
    path,
    structure_name,
  }: {
    variant = "missing_field";
    inherit path structure_name;
  };
  field_collision = {
    structure_name,
    field_name,
  }: {
    variant = "field_collision";
    inherit structure_name field_name;
  };
  structure_closure = {
    structure_name,
    field_name,
  }: {
    variant = "structure_closure";
    inherit structure_name field_name;
  };
  default_absence = {
    structure_name,
    field_name,
  }: {
    variant = "default_absence";
    inherit structure_name field_name;
  };
  port_mismatch = {
    path,
    expectation,
    finding,
  }: {
    variant = "port_mismatch";
    inherit path expectation finding;
  };
  dependency_shape = {
    port_name,
    adapter_name,
    dependency_name,
  }: {
    variant = "dependency_shape";
    inherit port_name adapter_name dependency_name;
  };
  dependency_absence = {
    path,
    dependency_name,
    port_name,
  }: {
    variant = "dependency_absence";
    inherit path dependency_name port_name;
  };
  dependency_excess = {
    path,
    dependency_name,
    port_name,
    count,
  }: {
    variant = "dependency_excess";
    inherit path dependency_name port_name count;
  };
  receiver_absence = {
    path,
    port_name,
  }: {
    variant = "receiver_absence";
    inherit path port_name;
  };
  reception_absence = {
    path,
    port_name,
  }: {
    variant = "reception_absence";
    inherit path port_name;
  };
  cycle = {paths}: {
    variant = "cycle";
    inherit paths;
  };
  membership_absence = {
    path,
    collection_name,
  }: {
    variant = "membership_absence";
    inherit path collection_name;
  };
  inherit descriptions path_text;
  description = error: descriptions.${error.variant} error;
}
