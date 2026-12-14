{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.pools.partitions {
  filesystem = ./filesystem;
  position = 1;
}
