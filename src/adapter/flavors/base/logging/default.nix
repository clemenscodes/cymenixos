{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    structure
    type
    ;
  inherit (core.process.structures) invocation;
in
port {
  adapter_cost = cost.activation;
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  interface = structure "logging interface" {
    recorder = structure.field invocation { };
    directory = structure.field type.text { };
  };
}
