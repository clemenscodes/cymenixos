{ cymenixos, ... }:
let
  declarations =
    cymenixos.tree.families."system/storage/pools/partitions/filesystem/declarations";
  inherit (cymenixos) linux ports;
in
cymenixos.linux.location_devices.file_system_adapter.volume {
  port = ports.system.storage.pools.partitions.subpool.volumes.filesystem;
  inherit (ports.system) storage;
  name = "ext4";
  growth = linux.volume_growth { inherit cymenixos; };
  declaration = declarations.ext4;
}
