{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    presence
    process
    structure
    ;
in
port {
  adapter_cost = cost.reboot;
  presence = presence.option;
  markers = [ authority.machine_marker ];
  reception.structure = cymenixos.linux.structures.services.bus_work;
  reception.presence = presence.requirement;
  interface = structure "message bus interface" {
    activation = structure.field process.structures.invocation { };
  };
}
