{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.hardware {
  disks = ./disks;
  firmware = ./firmware;
}
