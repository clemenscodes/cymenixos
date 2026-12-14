{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.pools.partitions {
  root = ./root;
}
