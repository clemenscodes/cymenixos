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
  ext4 = import ../. {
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
    encryption:
    ext4.implementation {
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
      entry_path = [ ];
      dependencies = {
        pool.devices.root = plain_device;
        partitions.entries.root = { inherit encryption; };
        storage.root = {
          pool = "system";
          partition = "root";
          volume = null;
        };
      };
    };
in
[
  {
    name = "an ext4 belongs to the file system of a partition";
    outcome = {
      port = ext4.port.key;
      inherit (ext4) name;
    };
    expectation = {
      port = "system.storage.pools.(pool).partitions.(partition).filesystem";
      name = "ext4";
    };
  }
  {
    name = "the ext4 the root of the storage names mounts at /";
    outcome = (outcome "plaintext").interface.mount_point;
    expectation = "/";
  }
  {
    name = "a plaintext partition is formatted ext4 on the device of its pool";
    outcome = (outcome "plaintext").interface.device;
    expectation = "PARTUUID=${identifier}";
  }
  {
    name = "a ciphertext partition is formatted ext4 on the device the unlocking opens";
    outcome = (outcome "ciphertext").interface.device;
    expectation = opened_device.path;
  }
  {
    name = "a plaintext partition yields no error";
    outcome = (outcome "plaintext").errors or [ ];
    expectation = [ ];
  }
]
