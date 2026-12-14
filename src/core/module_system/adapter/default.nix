{
  error,
  structure,
}:
declaration:
let
  inherit (builtins) attrNames filter hasAttr;
  inherit (declaration) port name;
  own_dependencies = declaration.dependencies or { };
  settings = declaration.settings or (structure name { });
  port_dependency_presence =
    dependency_name: hasAttr dependency_name port.dependencies;
  collision_error =
    field_name:
    error.collision.field {
      structure_name = "${name} dependencies";
      inherit field_name;
    };
  own_dependency_names = attrNames own_dependencies;
  collision_names = filter port_dependency_presence own_dependency_names;
in
{
  module_system_variant = "adapter";
  inherit port name settings;
  dependencies = port.dependencies // own_dependencies;
  inherit (declaration) implementation;
  kernel_interfaces = declaration.kernel_interfaces or [ ];
  realizations = declaration.realizations or [ ];
  required_realizations = declaration.required_realizations or [ ];
  declaration_errors = map collision_error collision_names;
}
