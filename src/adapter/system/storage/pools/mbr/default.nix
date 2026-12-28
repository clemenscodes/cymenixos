{ cymenixos, ... }:
let
  inherit (builtins) stringLength substring;
  inherit (cymenixos) adapter linux ports;
  inherit (cymenixos.packages.lib) toHexString toLower;
  disk_identifiers =
    cymenixos.tree.families."system/storage/pools/disk_identifiers";
  inherit (linux.structures.channels) boot_partitions;
  pool_layout = cymenixos.tree.families."system/storage/pools/layout";
  hexadecimal_text =
    index:
    let
      digits = toLower (toHexString index);
    in
    substring 0 (2 - stringLength digits) "00" + digits;
  partition_identifier =
    {
      serial,
      pool,
      index,
      ...
    }:
    "${
      disk_identifiers.signature { inherit serial pool; }
    }-${hexadecimal_text index}";
  disk_identifier = arguments: "0x${disk_identifiers.signature arguments}";
in
adapter {
  port = ports.system.storage.pools;
  name = "mbr";
  kernel_interfaces = [ "linux" ];
  required_realizations = [ "unlocking" ];
  inherit (pool_layout) realizations;
  dependencies.realizations = {
    boot_partitions = cymenixos.type.realizations "boot_partitions" boot_partitions;
  };
  implementation = cymenixos.linux.location_devices.implementation.pool {
    inherit (ports.system.hardware.disks) key;
    implementation = pool_layout.outcome {
      table = "mbr";
      types = {
        data = "83";
        efi_system = "ef";
      };
      boot_code_gap = true;
      partition_reference = "identifier";
      identifiers = {
        partition = partition_identifier;
        disk = disk_identifier;
      };
      extra_errors = _: [ ];
    };
  };
}
