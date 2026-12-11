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
    optionalString = condition: text: if condition then text else "";
    toUpper = _: "BOOT";
  };
  vfat = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit lib;
        util-linux = "/util-linux";
        writeShellApplication = program: "/${program.name}";
      };
    };
  };
  device = {
    path = "PARTUUID=5f39a1fb";
    step = null;
  };
  outcome =
    root_partition: mount_point:
    vfat.implementation {
      node = {
        inherit mount_point;
        options = [ ];
        subvolumes = { };
      };
      settings.volume_identifier = null;
      entries = {
        pool = "system";
        partition = "boot";
      };
      entry_path = [ ];
      dependencies = {
        pool.devices.boot = device;
        pool.partitions = [
          {
            name = "boot";
            identifier = "5f39a1fb";
          }
        ];
        partitions.entries.boot.encryption = "plaintext";
        unlocking = null;
        storage.root = {
          pool = "system";
          partition = root_partition;
          volume = null;
        };
      };
    };
  boot = outcome "root" "/boot";
in
[
  {
    name = "a vfat belongs to the file system of a partition";
    outcome = {
      port = vfat.port.key;
      inherit (vfat) name;
    };
    expectation = {
      port = "system.storage.pools.(pool).partitions.(partition).filesystem";
      name = "vfat";
    };
  }
  {
    name = "a vfat at /boot is formatted on the device of its pool and mounted there";
    outcome = {
      inherit (boot.interface) format device mount_point;
    };
    expectation = {
      format = "vfat";
      device = "PARTUUID=5f39a1fb";
      mount_point = "/boot";
    };
  }
  {
    name = "a vfat that the storage names as the root is an error";
    outcome = map (entry: entry.variant) (outcome "boot" null).errors;
    expectation = [ "type_mismatch" ];
  }
]
