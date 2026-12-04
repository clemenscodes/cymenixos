{ cymenixos, ... }:
let
  ports = {
    system.storage = {
      pools.partitions.filesystem = {
        key = "system.storage.pools.(pool).partitions.(partition).filesystem";
        dependencies = { };
      };
      unlocking.key = "system.storage.unlocking";
      key = "system.storage";
    };
    flavors = {
      startup.initramfs.key = "flavors.(flavor).startup.initramfs";
      base.hierarchy.key = "flavors.(flavor).base.hierarchy";
    };
  };
  lib = {
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
  };
  btrfs = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit lib;
        btrfs-progs = "/btrfs-progs";
        util-linux = "/util-linux";
      };
    };
  };
  identifier = cymenixos.storage.identifiers.partition {
    serial = "S6B0NL0W000001";
    pool = "system";
    partition = "root";
  };
  plain_device = {
    path = "PARTUUID=${identifier}";
    step = null;
  };
  opened_device = {
    path = "/dev/mapper/system-root";
    step = "unlocking system-root";
  };
  outcome =
    encryption: unlocking:
    btrfs.implementation {
      node = {
        mount_point = null;
        options = [ ];
        subvolumes = { };
      };
      settings.subvolumes = { };
      entries = {
        pool = "system";
        partition = "root";
      };
      dependencies = {
        pool.devices.root = plain_device;
        pool.partitions = [
          {
            name = "root";
            inherit identifier;
          }
        ];
        partitions.entries.root = { inherit encryption; };
        inherit unlocking;
        storage.root = {
          pool = "system";
          partition = "root";
          volume = null;
        };
      };
    };
  unlocking = {
    devices.${identifier} = opened_device;
  };
in
[
  {
    name = "a btrfs belongs to the file system of a partition";
    outcome = {
      port = btrfs.port.key;
      inherit (btrfs) name;
    };
    expectation = {
      port = "system.storage.pools.(pool).partitions.(partition).filesystem";
      name = "btrfs";
    };
  }
  {
    name = "the btrfs the root of the storage names mounts at /";
    outcome = (outcome "plaintext" null).interface.mount_point;
    expectation = "/";
  }
  {
    name = "a plaintext partition is formatted btrfs on the device of its pool";
    outcome = (outcome "plaintext" null).interface.device;
    expectation = "PARTUUID=${identifier}";
  }
  {
    name = "a ciphertext partition is formatted btrfs on the device the unlocking opens";
    outcome = (outcome "ciphertext" unlocking).interface.device;
    expectation = "/dev/mapper/system-root";
  }
  {
    name = "a ciphertext partition without an unlocking is a dependency absence";
    outcome =
      let
        result = outcome "ciphertext" null;
      in
      {
        errors = map (entry: {
          inherit (entry) variant key dependency_name;
        }) result.errors;
        inherit (result) contributions;
      };
    expectation = {
      errors = [
        {
          variant = "dependency_absence";
          key = "system.storage.unlocking";
          dependency_name = "unlocking";
        }
      ];
      contributions = [ ];
    };
  }
  {
    name = "a plaintext partition without an unlocking yields no error";
    outcome = (outcome "plaintext" null).errors or [ ];
    expectation = [ ];
  }
]
