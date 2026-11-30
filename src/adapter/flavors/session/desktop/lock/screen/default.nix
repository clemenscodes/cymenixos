{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.appearance) theme;
  inherit (ports.flavors.applications.files) directories;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter theme);
    directories = type.option (type.adapter directories);
  };
  settings = structure "lock screen" {
    appearance = field core.appearance.structures.exception { default = { }; };
  };
  interface = structure "lock screen interface" {
    command = field type.text { };
  };
}
