{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.applications.files) directories;
  library = structure "music library" {
    directory = field type.text { };
  };
  visualizer = structure "music visualizer" {
    pipe = field type.text { };
  };
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    directories = type.adapter directories;
  };
  interface = structure "music server interface" {
    library = field library { };
    socket = field type.text { };
    visualizer = field (type.option visualizer) { default = null; };
  };
}
