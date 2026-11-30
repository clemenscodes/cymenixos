{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (core.process) structures;
  credential = structure "credential" {
    address = field type.text { };
    invocation = field structures.invocation { };
  };
in
port {
  entry = "forge";
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "forge" {
    appearance = field core.appearance.structures.exception { default = { }; };
  };
  interface = structure "forge interface" {
    credentials = list_field credential;
  };
}
