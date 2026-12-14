{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    structure
    type
    ;
in
adapter {
  port = ports.system.hardware.firmware.platform;
  name = "libreboot";
  settings = structure "libreboot" {
    payload = structure.field (type.enumeration [
      "menu_file"
      "boot_sector"
      "kernel_payload"
    ]) { default = "menu_file"; };
  };
  implementation =
    { settings, ... }:
    {
      interface.start = settings.payload;
    };
}
