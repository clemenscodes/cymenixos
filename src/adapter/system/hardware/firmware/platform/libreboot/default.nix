{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    structure
    type
    ;
  payload_starts = {
    grub = "grub_configuration";
    seabios = "boot_sector";
    unlocker = "kernel_payload";
  };
in
adapter {
  port = ports.system.hardware.firmware.platform;
  name = "libreboot";
  settings = structure "libreboot" {
    payload = structure.field (type.enumeration [
      "grub"
      "seabios"
      "unlocker"
    ]) { default = "grub"; };
  };
  implementation =
    { settings, ... }:
    {
      interface.start = payload_starts.${settings.payload};
    };
}
