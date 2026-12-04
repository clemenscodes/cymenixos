{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    filter
    hashString
    listToAttrs
    sort
    substring
    ;
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    process
    ;
  inherit (packages) lib util-linux;
  inherit (lib) optional;
  retry = cymenixos.storage.device_retry;
  medium_identifier =
    pool:
    let
      digest = hashString "sha256" "cymenixos pool ${pool}";
    in
    "cymenixos-${substring 0 16 digest}";
  encryption_error =
    name:
    error.mismatch.type {
      path = [ ];
      expectation = "a partition the optical disc keeps in plaintext";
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
      identifier = medium_identifier pool;
      medium_directory = "/media/${pool}";
      medium_step_name = "medium ${pool}";
      partition_path = name: "partitions/${name}";
      partition_record = name: {
        inherit name;
        inherit (partitions.${name}) position size;
        identifier = partition_path name;
      };
      device = name: {
        inherit name;
        value = {
          path = "${medium_directory}/${partition_path name}";
          step = medium_step_name;
        };
      };
      ciphertext_presence = name: partitions.${name}.encryption == "ciphertext";
      ciphertext_names = filter ciphertext_presence names;
      medium_arguments = [
        "--mkdir"
        "--types"
        "iso9660"
        "--options"
        "ro"
        "LABEL=${identifier}"
        medium_directory
      ];
      medium_invocation = process.invocation "${util-linux}/bin/mount" medium_arguments;
      medium_step = process.step medium_step_name medium_invocation {
        predecessors = [ "device_preparation" ];
        inherit retry;
      };
      medium_contribution = contribution ports.flavors.startup.initramfs {
        modules.start = [
          "sr_mod"
          "isofs"
        ];
        steps.block_device = [ medium_step ];
      };
      errors = map encryption_error ciphertext_names;
    in
    {
      interface = {
        inherit (node) disks;
        inherit identifier;
        table = "iso9660";
        partitions = map partition_record names;
        devices = listToAttrs (map device names);
      };
      contributions = optional (errors == [ ]) medium_contribution;
      inherit errors;
    };
in
adapter {
  port = ports.system.storage.pools;
  name = "iso9660";
  receivers = [ ports.flavors.startup.initramfs ];
  implementation = cymenixos.storage.implementation.pool {
    inherit (ports.system.hardware.disks) key;
    implementation = pool_outcome;
  };
}
