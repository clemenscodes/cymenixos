{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "smart card interface" {
    access = structure.field (type.enumeration [ "shared_daemon" ]) { };
    standalone_server = structure.option_field type.text;
  };
}
