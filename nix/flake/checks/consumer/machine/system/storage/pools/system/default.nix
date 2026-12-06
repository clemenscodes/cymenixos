{ cymenixos }:
cymenixos.lib.x86_64-linux.ports.system.storage.pools {
  adapter = "gpt";
  disks = [
    "system"
  ];
  partitions = ./partitions;
}
