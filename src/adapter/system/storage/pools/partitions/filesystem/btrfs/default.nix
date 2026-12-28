{ cymenixos, ... }:
let
  declarations =
    cymenixos.tree.families."system/storage/pools/partitions/filesystem/declarations";
  inherit (cymenixos) ports;
in
cymenixos.linux.location_devices.file_system_adapter.partition {
  port = ports.system.storage.pools.partitions.filesystem;
  inherit (ports.system) storage;
  name = "btrfs";
  declaration = declarations.btrfs;
}
