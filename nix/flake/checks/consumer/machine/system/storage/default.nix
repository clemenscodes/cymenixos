{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage {
  adapter = "linux";
  root = {
    partition = "root";
    pool = "system";
  };
  disks = ./disks;
  pools = ./pools;
  shares = ./shares;
}
