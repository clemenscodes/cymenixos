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
      expectation = "a partition the optical disc retains in plaintext";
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
        };
      };
      ciphertext_presence = name: partitions.${name}.encryption;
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

      medium_work = {
        modules.start = [
          "sr_mod"
          "isofs"
        ];
        phases.block_device = [
          {
            location = [ pool ];
            stage = "presence";
            invocations = [ (medium_invocation // { inherit retry; }) ];
          }
        ];
      };
      errors = map encryption_error ciphertext_names;
    in
    {
      interface = {
        inherit (node) disks;
        inherit identifier;
        medium = "optical_disc";
        partitions = map partition_record names;
        devices = listToAttrs (map device names);
        realization.early = optional (errors == [ ]) medium_work;
      };
      inherit errors;
    };
in
adapter {
  port = ports.system.storage.pools;
  name = "iso9660";
  kernel_interfaces = [ "linux" ];
  realizations = [ "early" ];
  implementation = cymenixos.linux.location_devices.implementation.pool {
    inherit (ports.system.hardware.disks) key;
    implementation = pool_outcome;
  };
}
