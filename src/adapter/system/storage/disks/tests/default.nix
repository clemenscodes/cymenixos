{ cymenixos, ... }:
let
  inherit (builtins) attrNames removeAttrs;
  inherit (cymenixos) type;
  disks = import ../. {
    cymenixos = cymenixos // {
      ports = {
        system = {
          hardware.disks = { };
          startup.bootloader = { };
          storage.pools.partitions = {
            filesystem = { };
            subpool.volumes.filesystem = { };
          };
        };
        flavors.startup = {
          kernel = { };
          initramfs = { };
        };
      };
    };
  };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = disks.interface;
        inherit value;
      }
    );
  disk = {
    role = "system";
    serial = "cymenixos-system";
    file = "disk.raw";
    medium = "fixed_disk";
  };
in
[
  {
    name = "the disks are an option of the machine, and install";
    outcome = {
      adapters = disks.adapters.name;
      cost = disks.adapter_cost.name;
    };
    expectation = {
      adapters = "optional";
      cost = "installation";
    };
  }
  {
    name = "the disks read every port of the storage, the hardware, the boot and the flavors";
    outcome = attrNames disks.dependencies;
    expectation = [
      "bootloader"
      "disks"
      "endpoint"
      "flavors"
      "initramfs"
      "kernels"
      "partition_file_systems"
      "persistence"
      "pools"
      "storage"
      "subpools"
      "swap"
      "unlocking"
      "volume_file_systems"
    ];
  }
  {
    name = "an interface with its writer and every disk it writes conforms";
    outcome = errors {
      writer = cymenixos.packages.hello;
      disks = [ disk ];
    };
    expectation = [ ];
  }
  {
    name = "a writer that is the text of a path is a type mismatch";
    outcome = errors {
      writer = "/nix/store/disk-image";
      disks = [ disk ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a disk of the interface without its serial misses a field";
    outcome = errors {
      writer = cymenixos.packages.hello;
      disks = [ (removeAttrs disk [ "serial" ]) ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a disk of the interface on an optical disc conforms";
    outcome = errors {
      writer = cymenixos.packages.hello;
      disks = [
        (
          disk
          // {
            file = "disk.iso";
            medium = "optical_disc";
          }
        )
      ];
    };
    expectation = [ ];
  }
  {
    name = "a medium beside a fixed disk and an optical disc is a type mismatch";
    outcome = errors {
      writer = cymenixos.packages.hello;
      disks = [ (disk // { medium = "tape"; }) ];
    };
    expectation = [ "type_mismatch" ];
  }
]
