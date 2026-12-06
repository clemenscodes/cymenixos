{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (cymenixos.process.structures) invocation;
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  interface = structure "logging interface" {
    recorder = structure.field invocation { };
    directory = structure.field type.text { };
  };
}
