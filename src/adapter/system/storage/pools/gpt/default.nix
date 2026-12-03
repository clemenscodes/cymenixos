{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    filter
    length
    listToAttrs
    sort
    toString
    ;
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    structure
    ;
  inherit (packages) lib;
  inherit (lib) optional;
  device_paths = {
    identifier = record: "PARTUUID=${record.identifier}";
    label = record: "PARTLABEL=${record.name}";
  };
  partition_identifier = import ./identifier;
  pool_outcome =
    {
      node,
      settings,
      entries,
      dependencies,
      ...
    }:
    let
      inherit (settings) partition_reference;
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
          path = device_paths.${partition_reference} (partition_record name);
          step = null;
        };
      };
      ciphertext_presence = name: partitions.${name}.encryption == "ciphertext";
      encrypted_partition = name: {
        inherit (entries) pool;
        partition = name;
        identifier = identifier name;
        reference = partition_reference;
      };
      encrypted_partitions = map encrypted_partition (
        filter ciphertext_presence names
      );
      unlocking_contributions = optional (encrypted_partitions != [ ]) (
        contribution ports.system.storage.unlocking {
          partitions = encrypted_partitions;
        }
      );
      label_ambiguity = partition_reference == "label" && length node.disks > 1;
      ambiguity_error = error.mismatch.type {
        path = [
          "adapters"
          "gpt"
          "partition_reference"
        ];
        expectation = "a reference by label on a pool of a single disk";
        finding = "a pool of ${toString (length node.disks)} disks, whose labels repeat";
      };
    in
    {
      errors = optional label_ambiguity ambiguity_error;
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
