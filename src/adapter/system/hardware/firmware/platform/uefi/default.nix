{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
in
adapter {
  port = ports.system.hardware.firmware.platform;
  name = "uefi";
  implementation = _: {
    interface.start = "efi_application";
  };
}
