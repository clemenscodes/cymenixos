{ core, ports, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    structure
    type
    ;
in
port {
  adapter_cost = cost.reboot;
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  dependencies.logging = type.option (type.adapter ports.flavors.base.logging);
  reception.structure = core.services.structures.work.system;
  interface = structure "init interface" {
    program = structure.field type.text { };
  };
}
