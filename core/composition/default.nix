{
  module_system,
  authority,
  account,
  permission,
  error,
}: {
  machine_extensions ? [],
  environment_extensions ? [],
  account_extensions ? [],
}: let
  inherit (module_system) structure type;
  type_item = key: field_type: {
    inherit key;
    type = field_type;
  };
  type_children = parent:
    if parent.type.variant == "structure"
    then map (field_name: type_item "${parent.key}.${field_name}" parent.type.fields.${field_name}.type) (builtins.attrNames parent.type.fields)
    else if builtins.elem parent.type.variant ["option" "list" "map"]
    then [(type_item "${parent.key}/element" parent.type.element)]
    else [];
  structure_key = parent: field_type:
    if field_type.variant == "structure"
    then "structure:${field_type.name}"
    else parent;
  place_ports = field_key: field_type:
    map (entry: entry.type.port) (builtins.filter (entry: entry.type.variant == "adapter") (builtins.genericClosure {
      startSet = [(type_item (structure_key field_key field_type) field_type)];
      operator = parent: map (child: child // {key = structure_key child.key child.type;}) (type_children parent);
    }));
  marker_names = port: map (marker: marker.name) port.markers;
  authority_errors = {
    structure_name,
    expected_marker,
    other_marker,
    expectation,
    finding,
  }: fields:
    builtins.concatMap (field_name:
      builtins.concatMap (port:
        if builtins.elem expected_marker.name (marker_names port)
        then []
        else if builtins.elem other_marker.name (marker_names port)
        then [
          (error.authority_mismatch {
            inherit structure_name field_name expectation finding;
            port_name = port.name;
          })
        ]
        else [
          (error.authority_absence {
            inherit structure_name field_name;
            port_name = port.name;
          })
        ])
      (place_ports "field:${structure_name}.${field_name}" fields.${field_name}.type))
    (builtins.attrNames fields);
  extended_structure = base: extensions:
    builtins.foldl' (current: extension: builtins.foldl' structure.specification (structure.extension current extension.fields) (extension.specifications or [])) base extensions;
  environment =
    extended_structure (structure.open "environment" {
      authorization = structure.field permission.authorization_structure {default = {};};
    })
    environment_extensions;
  account_structure = extended_structure (account environment) account_extensions;
  machine =
    extended_structure (structure.open "machine" {
      accounts = structure.field (type.map account_structure) {default = {};};
      authorization = structure.field permission.authorization_structure {default = {};};
    })
    machine_extensions;
  environment_authority_errors = builtins.concatMap (extension:
    authority_errors {
      structure_name = "environment";
      expected_marker = authority.account_marker;
      other_marker = authority.machine_marker;
      expectation = "an account";
      finding = "the machine";
    }
    extension.fields)
  environment_extensions;
  machine_authority_errors = builtins.concatMap (extension:
    authority_errors {
      structure_name = "machine";
      expected_marker = authority.machine_marker;
      other_marker = authority.account_marker;
      expectation = "the machine";
      finding = "an account";
    }
    extension.fields)
  machine_extensions;
in {
  inherit environment machine;
  account = account_structure;
  declaration_errors = environment.declaration_errors ++ account_structure.declaration_errors ++ machine.declaration_errors ++ environment_authority_errors ++ machine_authority_errors;
}
