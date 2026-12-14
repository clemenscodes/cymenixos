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
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "firmware platform" {
    start = structure.field (type.enumeration [
      "boot_sector"
      "menu_file"
      "efi_application"
      "kernel_payload"
    ]) { };
  };
}
