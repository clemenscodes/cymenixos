{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    filter
    listToAttrs
    sort
    ;
  inherit (cymenixos) adapter error ports;
  archive_directory = pool: "/memory/${pool}";
  encryption_error =
    name:
    error.mismatch.type {
      path = [ ];
      expectation = "a partition the memory keeps in plaintext";
      finding = "the ciphertext partition ${name}";
    };
  pool_outcome =
    {
      node,
      entries,
      dependencies,
      ...
    }:
    let
      inherit (entries) pool;
      partitions = dependencies.partitions.entries;
      position_order =
        left: right: partitions.${left}.position < partitions.${right}.position;
      names = sort position_order (attrNames partitions);
      partition_path = name: "partitions/${name}";
      partition_record = name: {
        inherit name;
        inherit (partitions.${name}) position size;
        identifier = partition_path name;
      };
      device = name: {
        inherit name;
        value = {
          path = "${archive_directory pool}/${partition_path name}";
          step = null;
        };
      };
      ciphertext_presence = name: partitions.${name}.encryption == "ciphertext";
    in
    {
      interface = {
        inherit (node) disks;
        identifier = archive_directory pool;
        table = "memory";
        partitions = map partition_record names;
        devices = listToAttrs (map device names);
      };
      errors = map encryption_error (filter ciphertext_presence names);
    };
in
adapter {
  port = ports.system.storage.pools;
  name = "memory";
  implementation = cymenixos.storage.implementation.pool {
    inherit (ports.system.hardware.disks) key;
    implementation = pool_outcome;
  };
}
