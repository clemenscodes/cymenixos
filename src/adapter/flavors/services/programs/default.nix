{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (core.process.structures) invocation step;
in
port {
  entry = "program";
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ core.authority.machine_marker ];
  settings = structure "program" {
    steps = list_field step;
    handoff = field invocation { };
    rescue = field (type.option invocation) { default = null; };
    output = field (type.enumeration [
      "log"
      "console"
    ]) { default = "log"; };
  };
}
