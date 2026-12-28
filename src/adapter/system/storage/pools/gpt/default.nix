{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    filter
    length
    toString
    ;
  inherit (cymenixos)
    adapter
    error
    linux
    ports
    structure
    ;
  inherit (cymenixos.packages.lib) optional;
  inherit (cymenixos.packages) coreutils writeShellApplication;
  label_probe = writeShellApplication {
    name = "gpt-label-probe";
    runtimeInputs = [ coreutils ];
    text = ''
      for label in "$@"; do
        if [ ! -b "/dev/disk/by-partlabel/$label" ]; then
          echo "probe: no partition linked at /dev/disk/by-partlabel/$label"
          exit 1
        fi
      done
    '';
  };
  label_probes = names: [
    {
      probes = [
        {
          name = "partition_labels";
          invocation = cymenixos.process.invocation "${label_probe}/bin/gpt-label-probe" names;
          expectation = "partitions ${toString names} linked by their labels";
        }
      ];
    }
  ];
  disk_identifiers =
    cymenixos.tree.families."system/storage/pools/disk_identifiers";
  inherit (linux.structures.channels) boot_partitions;
  pool_layout = cymenixos.tree.families."system/storage/pools/layout";
  partition_identifier =
    {
      serial,
      pool,
      partition,
      ...
    }:
    disk_identifiers.partition { inherit serial pool partition; };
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
      partitions = arguments.dependencies.partitions.entries;
      system_presence = name: partitions.${name}.preservation == null;
      names = filter system_presence (attrNames partitions);
      outcome = pool_layout.outcome {
        table = "gpt";
        types = {
          data = "0fc63daf-8483-4772-8e79-3d69d8477de4";
          efi_system = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b";
          bios_boot = "21686148-6449-6e6f-744e-656564454649";
        };
        boot_code_gap = false;
        inherit partition_reference;
        identifiers = {
          partition = partition_identifier;
          inherit (disk_identifiers) disk;
        };
        extra_errors = ambiguity_errors partition_reference;
      } arguments;
      inherit (outcome) interface;
    in
    outcome
    // {
      interface = interface // {
        realization = interface.realization // {
          probes = label_probes names;
        };
      };
    };
in
adapter {
  port = ports.system.storage.pools;
  name = "gpt";
  kernel_interfaces = [ "linux" ];
  required_realizations = [ "unlocking" ];
  realizations = pool_layout.realizations ++ [ "probes" ];
  dependencies.realizations = {
    boot_partitions = cymenixos.type.realizations "boot_partitions" boot_partitions;
  };
  settings = structure "gpt" {
    partition_reference =
      structure.field cymenixos.storage.structures.partition_reference
        {
          default = "identifier";
        };
  };
  implementation = cymenixos.linux.location_devices.implementation.pool {
    inherit (ports.system.hardware.disks) key;
    implementation = pool_outcome;
  };
}
