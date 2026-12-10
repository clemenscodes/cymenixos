{ cymenixos, ... }:
let
  inherit (builtins) stringLength substring;
  inherit (cymenixos) adapter linux ports;
  inherit (cymenixos.packages.lib) toHexString toLower;
  inherit (cymenixos.storage) identifiers;
  pool_layout = linux.pool_layout { inherit cymenixos; };
  hexadecimal_number =
    number:
    let
      digits = toLower (toHexString number);
    in
    substring 0 (2 - stringLength digits) "00" + digits;
  partition_identifier =
    {
      serial,
      pool,
      number,
      ...
    }:
    "${
      identifiers.signature { inherit serial pool; }
    }-${hexadecimal_number number}";
  disk_identifier = arguments: "0x${identifiers.signature arguments}";
in
adapter {
  port = ports.system.storage.pools;
  name = "mbr";
  receivers = [
    ports.system.storage.unlocking
    ports.flavors.startup.initramfs
    ports.flavors.base.hierarchy
    ports.system.startup.bootloader
  ];
  implementation = cymenixos.storage.implementation.pool {
    inherit (ports.system.hardware.disks) key;
    implementation = pool_layout.outcome {
      table = "mbr";
      partition_reference = "identifier";
      identifiers = {
        partition = partition_identifier;
        disk = disk_identifier;
      };
      extra_errors = _: [ ];
    };
  };
}
