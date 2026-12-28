{ cymenixos }:
let
  inherit (builtins) attrNames mapAttrs;
  boot_file_system = import ../boot_file_system { inherit cymenixos; };
  plain_device = {
    path = "/dev/sda2";
    firmware_drivers = [ ];
  };
  volume_device = plain_device // {
    firmware_drivers = [ "/volume/volume_driver_x64.efi" ];
  };
  opened_device = plain_device // {
    firmware_drivers = null;
  };
  driver_names =
    drivers: if drivers == null then null else map baseNameOf drivers;
  file_system_record = file_system: {
    inherit (file_system) mount_point root;
    firmware_drivers = driver_names file_system.firmware_drivers;
  };
  boot_records = value: map file_system_record value.file_systems;
  boot_entries = {
    pool = "system";
    partition = "boot";
  };
  file_systems =
    arguments:
    let
      values = boot_file_system (arguments // { entries = boot_entries; });
    in
    {
      records = map boot_records values;
    };
  mount = mount_point: {
    inherit mount_point;
    root = "";
  };
  family = import ../. {
    cymenixos = cymenixos // {
      packages = { };
    };
  };
  declarations = removeAttrs family [ "module_system_variant" ];
  declaration_fields = _: attrNames;
  declaration_channels = _: declaration: declaration.realizations;
  channel_names = [
    "early"
    "root"
    "boot"
    "probes"
  ];
  plain_fields = [
    "implementation"
    "kernel_interfaces"
    "realizations"
    "required_realizations"
  ];
in
[
  {
    name =
      "a file system hands the bootloader the entries of its location, so a bootloader finds the"
      + " file system of the partition it names";
    outcome =
      let
        values = boot_file_system {
          image_name = null;
          device = plain_device;
          entries = boot_entries;
          mounts = [ (mount "/efi") ];
        };
      in
      map (value: map (file_system: file_system.entries) value.file_systems) values;
    expectation = [ [ boot_entries ] ];
  }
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
    name =
      "every declaration states settings beside its interfaces, its channels and its"
      + " implementation";
    outcome = mapAttrs declaration_fields declarations;
    expectation = {
      btrfs = plain_fields ++ [ "settings" ];
      ext4 = plain_fields ++ [ "settings" ];
      vfat = plain_fields ++ [ "settings" ];
      zfs = plain_fields ++ [ "settings" ];
    };
  }
  {
    name =
      "a file system on a partition hands the bootloader its mount point, its root "
      + "and the driver of EfiFs of its format";
    outcome = file_systems {
      image_name = "ext2_x64.efi";
      device = plain_device;
      mounts = [ (mount "/boot") ];
    };
    expectation = {
      records = [
        [
          {
            mount_point = "/boot";
            root = "";
            firmware_drivers = [ "ext2_x64.efi" ];
          }
        ]
      ];
    };
  }
  {
    name =
      "a btrfs on a volume of LVM hands the bootloader a record for its top level and for every "
      + "subvolume, each with the volume driver before the driver of btrfs";
    outcome =
      (file_systems {
        image_name = "btrfs_x64.efi";
        device = volume_device;
        mounts = [
          (mount null)
          {
            mount_point = "/boot";
            root = "/boot";
          }
          {
            mount_point = "/nix";
            root = "/nix";
          }
        ];
      }).records;
    expectation = [
      [
        {
          mount_point = "/boot";
          root = "/boot";
          firmware_drivers = [
            "volume_driver_x64.efi"
            "btrfs_x64.efi"
          ];
        }
        {
          mount_point = "/nix";
          root = "/nix";
          firmware_drivers = [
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
        (file_systems {
          image_name = null;
          device = plain_device;
          mounts = [ (mount "/boot") ];
        }).records;
      volume =
        (file_systems {
          image_name = null;
          device = volume_device;
          mounts = [ (mount "/boot") ];
        }).records;
    };
    expectation = {
      partition = [
        [
          {
            mount_point = "/boot";
            root = "";
            firmware_drivers = [ ];
          }
        ]
      ];
      volume = [
        [
          {
            mount_point = "/boot";
            root = "";
            firmware_drivers = [ "volume_driver_x64.efi" ];
          }
        ]
      ];
    };
  }
  {
    name =
      "a dataset of ZFS names its root by its dataset and an @, and a device the firmware cannot "
      + "see, such as an opened volume of LUKS, retains the root for GRUB and states no drivers";
    outcome = {
      dataset =
        (file_systems {
          image_name = "zfs_x64.efi";
          device = plain_device;
          mounts = [
            {
              mount_point = "/boot";
              root = "/boot@";
            }
          ];
        }).records;
      opened =
        (file_systems {
          image_name = "ext2_x64.efi";
          device = opened_device;
          mounts = [ (mount "/boot") ];
        }).records;
    };
    expectation = {
      dataset = [
        [
          {
            mount_point = "/boot";
            root = "/boot@";
            firmware_drivers = [ "zfs_x64.efi" ];
          }
        ]
      ];
      opened = [
        [
          {
            mount_point = "/boot";
            root = "";
            firmware_drivers = null;
          }
        ]
      ];
    };
  }
  {
    name = "a file system without a mount point hands the bootloader nothing";
    outcome = file_systems {
      image_name = "zfs_x64.efi";
      device = plain_device;
      mounts = [ (mount null) ];
    };
    expectation = {
      records = [ ];
    };
  }
  {
    name = "every file system offers the channels early, root, boot and probes";
    outcome = mapAttrs declaration_channels declarations;
    expectation = {
      btrfs = channel_names;
      ext4 = channel_names;
      vfat = channel_names;
      zfs = channel_names;
    };
  }
]
