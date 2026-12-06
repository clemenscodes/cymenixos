{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.hardware.firmware.platform {
  adapter = "libreboot";
}
