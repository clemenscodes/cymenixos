{ cymenixos }:
let
  inherit (builtins) attrNames mapAttrs;
  firmware_driver_contribution = import ../firmware_driver { inherit cymenixos; };
  plain_device = {
    path = "/dev/sda2";
    step = null;
    firmware_drivers = [ ];
  };
  volume_device = plain_device // {
    firmware_drivers = [ "/volume/volume_driver_x64.efi" ];
  };
  opened_device = plain_device // {
    firmware_drivers = null;
  };
  image_set = set: {
    inherit (set) mount_points;
    images = map baseNameOf set.images;
  };
  record_sets = record: map image_set record.value.firmware_drivers;
  driver_sets =
    arguments:
    let
      contributions = firmware_driver_contribution arguments;
    in
    {
      receivers = map (record: record.receiver.key) contributions;
      sets = map record_sets contributions;
    };
  declarations = import ../. {
    cymenixos = cymenixos // {
      packages = { };
    };
  };
  receiver_key = receiver: receiver.key;
  declaration_fields = _: attrNames;
  declaration_receivers = _: declaration: map receiver_key declaration.receivers;
  receiver_keys = [
    "flavors.(flavor).startup.initramfs"
    "flavors.(flavor).base.hierarchy"
    "system.startup.bootloader"
  ];
  plain_fields = [
    "implementation"
    "receivers"
  ];
in
[
  {
    name = "the file systems share the declarations of ext4, btrfs, vfat and zfs";
    outcome = attrNames declarations;
    expectation = [
      "btrfs"
      "ext4"
      "vfat"
      "zfs"
    ];
  }
  {
    name = "btrfs and zfs alone state settings beside their receivers and their implementation";
    outcome = mapAttrs declaration_fields declarations;
    expectation = {
      btrfs = plain_fields ++ [ "settings" ];
      ext4 = plain_fields;
      vfat = plain_fields;
      zfs = plain_fields ++ [ "settings" ];
    };
  }
  {
    name =
      "a file system on a partition hands the bootloader the driver of EfiFs "
      + "of its format with its mount point";
    outcome = driver_sets {
      image_name = "ext2_x64.efi";
      device = plain_device;
      mount_points = [ "/boot" ];
    };
    expectation = {
      receivers = [ "system.startup.bootloader" ];
      sets = [
        [
          {
            mount_points = [ "/boot" ];
            images = [ "ext2_x64.efi" ];
          }
        ]
      ];
    };
  }
  {
    name =
      "a file system on a volume of LVM hands the bootloader the volume driver "
      + "before the driver of its format, with the mount points of its subvolumes";
    outcome =
      (driver_sets {
        image_name = "btrfs_x64.efi";
        device = volume_device;
        mount_points = [
          null
          "/boot"
          "/nix"
        ];
      }).sets;
    expectation = [
      [
        {
          mount_points = [
            "/boot"
            "/nix"
          ];
          images = [
            "volume_driver_x64.efi"
            "btrfs_x64.efi"
          ];
        }
      ]
    ];
  }
  {
    name =
      "vfat, which the firmware reads itself, hands the bootloader the drivers of its device "
      + "alone, none on a partition";
    outcome = {
      partition =
        (driver_sets {
          image_name = null;
          device = plain_device;
          mount_points = [ "/boot" ];
        }).sets;
      volume =
        (driver_sets {
          image_name = null;
          device = volume_device;
          mount_points = [ "/boot" ];
        }).sets;
    };
    expectation = {
      partition = [
        [
          {
            mount_points = [ "/boot" ];
            images = [ ];
          }
        ]
      ];
      volume = [
        [
          {
            mount_points = [ "/boot" ];
            images = [ "volume_driver_x64.efi" ];
          }
        ]
      ];
    };
  }
  {
    name =
      "a file system without a mount point or on a device the firmware cannot see, "
      + "such as an opened volume of LUKS, hands the bootloader nothing";
    outcome = {
      unmounted = driver_sets {
        image_name = "zfs_x64.efi";
        device = plain_device;
        mount_points = [ null ];
      };
      opened = driver_sets {
        image_name = "ext2_x64.efi";
        device = opened_device;
        mount_points = [ "/boot" ];
      };
    };
    expectation = {
      unmounted = {
        receivers = [ ];
        sets = [ ];
      };
      opened = {
        receivers = [ ];
        sets = [ ];
      };
    };
  }
  {
    name = "every file system contributes to the initramfs, the hierarchy and the bootloader";
    outcome = mapAttrs declaration_receivers declarations;
    expectation = {
      btrfs = receiver_keys;
      ext4 = receiver_keys;
      vfat = receiver_keys;
      zfs = receiver_keys;
    };
  }
]
