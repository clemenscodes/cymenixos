{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.hardware.disks {
  memory = ./memory;
}
