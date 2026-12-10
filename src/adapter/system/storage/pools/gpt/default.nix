{ cymenixos, ... }:
let
  inherit (builtins) length toString;
  inherit (cymenixos)
    adapter
    error
    linux
    ports
    structure
    ;
  inherit (cymenixos.packages.lib) optional;
  inherit (cymenixos.storage) identifiers;
  pool_layout = linux.pool_layout { inherit cymenixos; };
  partition_identifier =
    {
      serial,
      pool,
      partition,
      ...
    }:
    identifiers.partition { inherit serial pool partition; };
  ambiguity_errors =
    partition_reference: node:
    let
      disk_count = length node.disks;
      ambiguity_error = error.mismatch.type {
        path = [
          "adapters"
          "gpt"
          "partition_reference"
        ];
        expectation = "a reference by label on a pool of a single disk";
        finding = "a pool of ${toString disk_count} disks, whose labels repeat";
      };
    in
    optional (partition_reference == "label" && disk_count > 1) ambiguity_error;
  pool_outcome =
    arguments:
    let
      inherit (arguments.settings) partition_reference;
    in
    pool_layout.outcome {
      table = "gpt";
      inherit partition_reference;
      identifiers = {
        partition = partition_identifier;
        inherit (identifiers) disk;
      };
      extra_errors = ambiguity_errors partition_reference;
    } arguments;
in
adapter {
  port = ports.system.storage.pools;
  name = "gpt";
  receivers = [
    ports.system.storage.unlocking
    ports.flavors.startup.initramfs
    ports.flavors.base.hierarchy
    ports.system.startup.bootloader
  ];
  settings = structure "gpt" {
    partition_reference =
      structure.field cymenixos.storage.structures.partition_reference
        {
          default = "identifier";
        };
  };
  implementation = cymenixos.storage.implementation.pool {
    inherit (ports.system.hardware.disks) key;
    implementation = pool_outcome;
  };
}
