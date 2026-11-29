{structure}: declaration: {
  module_system_variant = "port";
  inherit (declaration) name adapter_cost;
  settings = declaration.settings or (structure.closed "${declaration.name} settings" {});
  interface = declaration.interface or (structure.closed "${declaration.name} interface" {});
  dependencies = declaration.dependencies or {};
  reception = declaration.reception or null;
  markers = declaration.markers or [];
}
