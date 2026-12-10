{ cymenixos, ... }:
let
  inherit (cymenixos) linux ports;
in
cymenixos.storage.file_system_adapter.volume {
  port = ports.system.storage.pools.partitions.subpool.volumes.filesystem;
  inherit (ports.system) storage;
  name = "btrfs";
  growth = linux.volume_growth { inherit cymenixos; };
  declaration = (linux.file_system_declarations { inherit cymenixos; }).btrfs;
}
