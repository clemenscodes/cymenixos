{ cymenixos, ... }:
cymenixos.settings.system.storage {
  adapter = "linux";
  root = {
    partition = "root";
    pool = "system";
  };
  disks = ./disks;
  pools = ./pools;
  shares = ./shares;
}
