{ cymenixos, ... }:
let
  port_key =
    "system.storage.pools.(pool).partitions.(partition)"
    + ".subpool.volumes.(volume).filesystem";
  ports = {
    system.storage = {
      key = "system.storage";
      pools.partitions.subpool.volumes.filesystem = {
        key = port_key;
        dependencies = { };
      };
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
  outcome =
    volume:
    ext4.implementation {
      node = {
        mount_point = "/home";
        options = [ ];
        subvolumes = { };
      };
      settings.subvolumes = { };
      entries = {
        pool = "system";
        partition = "vault";
        inherit volume;
      };
      dependencies = {
        subpool.devices = {
          root = {
            path = "/dev/mapper/vault-root";
            step = "subpool vault";
          };
          home = {
            path = "/dev/mapper/vault-home";
            step = "subpool vault";
          };
        };
        storage.root = {
          pool = "system";
          partition = "boot";
          volume = null;
        };
      };
    };
in
[
  {
    name = "an ext4 belongs to the file system of a volume";
    outcome = {
      port = ext4.port.key;
      inherit (ext4) name;
    };
    expectation = {
      port = port_key;
      name = "ext4";
    };
  }
  {
    name = "a volume is formatted ext4 on the device its subpool opens for it";
    outcome = map (volume: (outcome volume).interface.device) [
      "root"
      "home"
    ];
    expectation = [
      "/dev/mapper/vault-root"
      "/dev/mapper/vault-home"
    ];
  }
  {
    name = "the interface of the file system of a volume names its format";
    outcome = (outcome "home").interface.format;
    expectation = "ext4";
  }
]
