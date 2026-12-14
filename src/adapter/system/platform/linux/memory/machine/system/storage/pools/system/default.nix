{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.pools {
  adapter = "memory";
  disks = [ "memory" ];
  partitions = ./partitions;
}
