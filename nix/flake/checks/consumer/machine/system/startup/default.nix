{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.startup {
  bootloader = ./bootloader;
}
