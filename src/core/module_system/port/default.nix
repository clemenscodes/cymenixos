{ structure }:
declaration: {
  module_system_variant = "port";
  inherit (declaration) adapter_cost adapters;
  entry = declaration.adapters.entry_name;
  settings = declaration.settings or (structure "port" { });
  collection = declaration.collection or (structure "collection" { });
  interface = declaration.interface or (structure "interface" { });
  dependencies = declaration.dependencies or { };
  markers = declaration.markers or [ ];
  admission = declaration.admission or null;
  binding = declaration.binding or null;
}
