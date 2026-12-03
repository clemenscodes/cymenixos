{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
in
adapter {
  port = ports.system.hardware.firmware.platform;
  name = "bios";
  implementation = _: {
    interface.start = "boot_sector";
  };
}
