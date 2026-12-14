{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage {
  adapter = "linux";
  disks = ./disks;
  pools = ./pools;
  root = {
    pool = "system";
    partition = "root";
  };
}
