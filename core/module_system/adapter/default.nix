{
  error,
  structure,
}: declaration: let
  inherit (declaration) port name;
  own_settings = declaration.settings or (structure.closed "${port.name}/${name} settings" {});
  own_dependencies = declaration.dependencies or {};
  dependencies = port.dependencies // own_dependencies;
  structure_name = "${port.name}/${name}";
  settings_collision_errors =
    map (field_name: error.field_collision {inherit structure_name field_name;})
    (builtins.filter (field_name: builtins.hasAttr field_name port.settings.fields) (builtins.attrNames own_settings.fields));
  dependency_collision_errors = map (field_name:
    error.field_collision {
      structure_name = "${structure_name} dependencies";
      inherit field_name;
    })
  (builtins.filter (dependency_name: builtins.hasAttr dependency_name port.dependencies) (builtins.attrNames own_dependencies));
  dependency_shape_errors = map (dependency_name:
    error.dependency_shape {
      port_name = port.name;
      adapter_name = name;
      inherit dependency_name;
    })
  (builtins.filter (dependency_name: !(builtins.elem dependencies.${dependency_name}.variant ["adapter" "option" "list"]) || (dependencies.${dependency_name}.variant != "adapter" && dependencies.${dependency_name}.element.variant != "adapter")) (builtins.attrNames dependencies));
in {
  module_system_variant = "adapter";
  inherit port name dependencies;
  inherit (declaration) implementation;
  receivers = declaration.receivers or [];
  settings = structure.closed structure_name (port.settings.fields // own_settings.fields);
  declaration_errors = settings_collision_errors ++ dependency_collision_errors ++ dependency_shape_errors ++ port.settings.declaration_errors ++ own_settings.declaration_errors;
  __functor = adapter: settings: {
    module_system_variant = "selection";
    inherit adapter settings;
  };
}
