{ cymenixos, ... }:
let
  inherit (cymenixos)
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
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "firmware platform" {
    start = structure.field (type.enumeration [
      "boot_sector"
      "grub_configuration"
      "efi_application"
    ]) { };
  };
}
