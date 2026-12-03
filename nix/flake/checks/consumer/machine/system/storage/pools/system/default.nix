{ cymenixos, ... }:
cymenixos.settings.system.storage.pools {
  adapter = "gpt";
  disks = [
    "system"
  ];
  partitions = ./partitions;
}
