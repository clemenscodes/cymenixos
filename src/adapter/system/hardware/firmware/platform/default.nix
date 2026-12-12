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
  adapters = cardinality.required;
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  interface = structure "firmware platform" {
    start = structure.field (type.enumeration [
      "boot_sector"
      "grub_configuration"
      "efi_application"
      "kernel_payload"
    ]) { };
  };
}
