{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    structure
    type
    ;
  key = structure "factor key" {
    origin = structure.field (type.enumeration [
      "console"
      "file"
    ]) { };
    path = structure.field (type.option type.text) { default = null; };
  };
in
port {
  adapter_cost = cost.activation;
  entry = "factor";
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  interface = structure "factor interface" {
    key = structure.field key { };
  };
}
