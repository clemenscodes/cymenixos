{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.pools {
  adapter = "gpt";
  disks = [
    "system"
  ];
  partitions = ./partitions;
}
