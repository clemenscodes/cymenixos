{ cymenixos, ... }:
let
  inherit (cymenixos) linux ports;
in
cymenixos.storage.file_system_adapter.partition {
  port = ports.system.storage.pools.partitions.filesystem;
  inherit (ports.system.storage) unlocking;
  inherit (ports.system) storage;
  name = "btrfs";
  declaration = (linux.file_system_declarations { inherit cymenixos; }).btrfs;
}
