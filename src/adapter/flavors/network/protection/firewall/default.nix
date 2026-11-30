{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (core.network.structures) firewall;
  connection_tracking = type.enumeration [
    "strictness"
    "tolerance"
  ];
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.machine_marker ];
  settings = structure "firewall" {
    openings = structure.list_field firewall.opening;
    connection_tracking = structure.field connection_tracking {
      default = "strictness";
    };
  };
  reception.structure = firewall.work;
}
