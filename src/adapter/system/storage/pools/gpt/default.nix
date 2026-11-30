{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    attrNames
    filter
    listToAttrs
    sort
    ;
  inherit (packages) lib;
  inherit (lib) optional;
  inherit (core.module_system) adapter contribution;
  partition_identifier = import ./identifier;
  pool_outcome =
    {
      node,
      entries,
      dependencies,
      ...
    }:
    let
      partitions = dependencies.partitions.entries;
      position_order =
        left: right: partitions.${left}.position < partitions.${right}.position;
      names = sort position_order (attrNames partitions);
      identifier =
        name:
        partition_identifier {
          inherit (entries) pool;
          partition = name;
        };
      partition_record = name: {
        inherit name;
        inherit (partitions.${name}) position size purpose;
        identifier = identifier name;
      };
      device = name: {
        inherit name;
        value = {
          path = "PARTUUID=${identifier name}";
          step = null;
        };
      };
      ciphertext_presence = name: partitions.${name}.encryption == "ciphertext";
      encrypted_partition = name: {
        inherit (entries) pool;
        partition = name;
        identifier = identifier name;
      };
      encrypted_partitions = map encrypted_partition (
        filter ciphertext_presence names
      );
      unlocking_contributions = optional (encrypted_partitions != [ ]) (
        contribution ports.system.storage.unlocking {
          partitions = encrypted_partitions;
        }
      );
    in
    {
      interface = {
        inherit (node) disks;
        partitions = map partition_record names;
        devices = listToAttrs (map device names);
      };
      contributions = unlocking_contributions;
    };
in
adapter {
  port = ports.system.storage.pools;
  name = "gpt";
  receivers = [ ports.system.storage.unlocking ];
  implementation = core.storage.implementation.pool {
    inherit (ports.system.hardware.disks) key;
    implementation = pool_outcome;
  };
}
