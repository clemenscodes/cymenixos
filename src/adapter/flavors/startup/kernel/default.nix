{ core, ... }:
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
  reception.structure = core.startup.structures.work.kernel;
  interface = structure "kernel interface" {
    image = structure.field type.text { };
    modules = structure.field type.derivation { };
    parameters = structure.field (type.list type.text) { };
  };
}
