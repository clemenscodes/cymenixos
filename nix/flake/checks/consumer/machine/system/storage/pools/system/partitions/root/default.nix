{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.pools.partitions {
  position = 1;
  filesystem = ./filesystem;
}
