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
  adapter_cost = cost.installation;
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  interface = structure "firmware platform" {
    start = structure.field (type.enumeration [
      "boot_sector"
      "grub_configuration"
    ]) { };
  };
}
