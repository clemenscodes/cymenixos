{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.hardware.disks {
  system = ./system;
}
