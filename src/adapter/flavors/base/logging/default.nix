{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    presence
    structure
    type
    ;
  inherit (cymenixos.process.structures) invocation;
in
port {
  adapter_cost = cost.activation;
  presence = presence.requirement;
  markers = [ authority.machine_marker ];
  interface = structure "logging interface" {
    recorder = structure.field invocation { };
    directory = structure.field type.text { };
  };
}
