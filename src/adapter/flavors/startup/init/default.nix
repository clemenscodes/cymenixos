{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    ports
    presence
    services
    structure
    type
    ;
in
port {
  adapter_cost = cost.reboot;
  presence = presence.requirement;
  markers = [ authority.machine_marker ];
  dependencies.logging = type.option (type.adapter ports.flavors.base.logging);
  reception.structure = services.structures.work.system;
  interface = structure "init interface" {
    program = structure.field type.text { };
  };
}
