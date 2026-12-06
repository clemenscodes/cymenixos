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
  inherit (cymenixos.network.structures) firewall;
  connection_tracking = type.enumeration [
    "strictness"
    "tolerance"
  ];
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "firewall" {
    openings = structure.list_field firewall.opening;
    connection_tracking = structure.field connection_tracking {
      default = "strictness";
    };
  };
  reception.structure = firewall.work;
}
