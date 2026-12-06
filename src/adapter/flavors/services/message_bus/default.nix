{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    presence
    process
    structure
    ;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.reboot;
  markers = [ authority.machine_marker ];
  reception.structure = cymenixos.linux.structures.services.bus_work;
  reception.presence = presence.requirement;
  interface = structure "message bus interface" {
    activation = structure.field process.structures.invocation { };
  };
}
