{ cymenixos }:
cymenixos.lib.x86_64-linux.ports.system.storage {
  adapter = "linux";
  root = {
    partition = "root";
    pool = "system";
  };
  disks = ./disks;
  pools = ./pools;
  shares = ./shares;
}
