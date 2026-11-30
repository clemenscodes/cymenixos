{
  core,
  packages,
  platform,
}:
let
  inherit (builtins) match;
  flavor = {
    startup = {
      kernel.adapter = "linux";
      initramfs.adapter = "cpio";
      init.adapter = "runit";
    };
    base = {
      hierarchy.adapter = "linux";
      userland.adapter = "gnu";
      logging.adapter = "svlogd";
    };
    session.login = {
      adapter = "agetty";
      terminals = [ "ttyS0" ];
    };
    identity.host_name = {
      adapter = "linux";
      name = "cymenixos";
    };
    virtualization.hardware.adapter = "qemu";
  };
  root_partition = {
    pool = "system";
    partition = "root";
  };
  ext4_root = {
    position = 1;
    filesystem.adapter = "ext4";
  };
  machine =
    {
      partitions ? {
        root = ext4_root;
      },
      root ? root_partition,
      roles ? [ "system" ],
      firmware ? "libreboot",
      bootloader ? "grub_libreboot",
    }:
    platform.machine {
      system = {
        users.adapter = "account_database";
        hardware = {
          disks.system.serial = "cymenixos-system";
          firmware.platform.adapter = firmware;
          processor.adapter = "amd";
        };
        startup.bootloader.adapter = bootloader;
        storage = {
          adapter = "linux";
          inherit root;
          pools.system = {
            adapter = "gpt";
            disks = roles;
            inherit partitions;
          };
          disks.adapter = "image";
        };
      };
      flavors = {
        default_flavor = "console";
        console = flavor;
      };
    };
  descriptions = arguments: map core.error.description (machine arguments).errors;
  disks_interface =
    arguments: (machine arguments).outcome.interfaces."system.storage.disks";
  writer_text = arguments: (disks_interface arguments).writer.text;
  text_presence = text: pattern: match ".*${pattern}.*" text != null;
  ext4_text = writer_text { };
  ext4_presence = text_presence ext4_text;
  btrfs_root = subvolumes: {
    root = {
      position = 1;
      filesystem = {
        adapter = "btrfs";
        adapters.btrfs = { inherit subvolumes; };
      };
    };
  };
  btrfs_text = writer_text {
    partitions = btrfs_root {
      home.mount_point = "/home";
      logs.mount_point = "/var/log";
    };
  };
  btrfs_presence = text_presence btrfs_text;
  bios_partitions = {
    bios_boot = {
      position = 1;
      size = "1M";
      purpose = "boot_code";
    };
    root = ext4_root // {
      position = 2;
    };
  };
  bios_arguments = {
    partitions = bios_partitions;
    firmware = "bios";
    bootloader = "grub_bios";
  };
  bios_text = writer_text bios_arguments;
  data_type = "0FC63DAF-8483-4772-8E79-3D69D8477DE4";
  boot_code_type = "21686148-6449-6E6F-744E-656564454649";
  root_volume = {
    root = {
      position = 1;
      subpool = {
        adapter = "lvm";
        name = "system";
        volumes.root = {
          size = "1G";
          filesystem.adapter = "ext4";
        };
      };
    };
  };
  interfaces = (machine { }).outcome.interfaces;
  image = import ../. {
    inherit core packages;
    ports.system.storage.disks.key = "system.storage.disks";
  };
  file_system_key = "system.storage.pools.system.partitions.root.filesystem";
  xfs_errors =
    map core.error.description
      (image.implementation {
        dependencies = {
          storage = interfaces."system.storage";
          disks.entries.system.serial = "cymenixos-system";
          pools.system = interfaces."system.storage.pools.system";
          partition_file_systems."system.root" = interfaces.${file_system_key} // {
            format = "xfs";
          };
          volume_file_systems = { };
          bootloader = interfaces."system.startup.bootloader";
          hierarchies.console = interfaces."flavors.console.base.hierarchy";
          flavors.settings.default_flavor = "console";
        };
      }).errors;
in
[
  {
    name = "a root partition of ext4 is written with mke2fs";
    outcome = {
      errors = descriptions { };
      creation = text_presence ext4_text ''mke2fs -q -t ext4 -d "\$root" '';
    };
    expectation = {
      errors = [ ];
      creation = true;
    };
  }
  {
    name = "the image names the first disk of the root pool by its serial";
    outcome = (disks_interface { }).disks;
    expectation = [
      {
        role = "system";
        serial = "cymenixos-system";
        file = "disk.raw";
      }
    ];
  }
  {
    name = "the writer places the generation it receives into the menu";
    outcome = {
      activation = ext4_presence "init=@generation@/flavors/console/activation";
      placement = ext4_presence "s[|]@generation@[|][$]generation[|]g";
      boot = ext4_presence "/boot/cymenixos/[$]generation_name/console";
    };
    expectation = {
      activation = true;
      placement = true;
      boot = true;
    };
  }
  {
    name = "a root of a format the image cannot write is an error";
    outcome = xfs_errors;
    expectation = [
      (
        "adapter: expected a root file system the image writes, btrfs, ext4, "
        + "found xfs"
      )
    ];
  }
  {
    name = "a root partition of btrfs is written with every subvolume";
    outcome = {
      creation = btrfs_presence "mkfs.btrfs --quiet --label root --rootdir";
      subvolumes = btrfs_presence "--subvol rw:home --subvol rw:logs root.raw";
    };
    expectation = {
      creation = true;
      subvolumes = true;
    };
  }
  {
    name = "a subvolume takes the content of its mount point";
    outcome = {
      logs = btrfs_presence ''mv "\$root/var/log" "\$root/logs"'';
      home = btrfs_presence ''mv "\$root/home"'';
    };
    expectation = {
      logs = true;
      home = false;
    };
  }
  {
    name = "a root on a subvolume is an error";
    outcome = descriptions {
      partitions = btrfs_root { system.mount_point = "/"; };
    };
    expectation = [
      (
        "system.storage.disks.adapter: expected a root on the top level of "
        + "its file system, found a root on a subvolume"
      )
    ];
  }
  {
    name = "a root whose partition has no file system is an error";
    outcome = descriptions { partitions.root.position = 1; };
    expectation = [
      (
        "system.storage.disks: expected a file system on the root that the "
        + "storage states, found the partition root without one"
      )
    ];
  }
  {
    name = "a root on a volume of a subpool is an error";
    outcome = descriptions {
      partitions = root_volume;
      root = root_partition // {
        volume = "root";
      };
    };
    expectation = [
      (
        "system.storage.disks.adapter: expected a root file system on a "
        + "partition, found the volume root of a subpool"
      )
    ];
  }
  {
    name = "a root in a partition its pool lacks is an error of the storage";
    outcome = descriptions {
      root = root_partition // {
        partition = "vault";
      };
    };
    expectation = [
      (
        "system.storage.root.partition: the collection of the port "
        + "system.storage.pools.(pool).partitions.(partition) has no entry vault"
      )
    ];
  }
  {
    name = "a role of the root pool that no disk states is an error of the pool";
    outcome = descriptions {
      roles = [
        "system"
        "data"
      ];
    };
    expectation = [
      (
        "system.storage.pools.system.disks[1]: the collection of the port "
        + "system.hardware.disks.(disk) has no entry data"
      )
    ];
  }
  {
    name = "a pool of the root without a disk is an error";
    outcome = descriptions { roles = [ ]; };
    expectation = [
      (
        "system.storage.disks: expected a disk of the pool system of the "
        + "root, found none"
      )
    ];
  }
  {
    name = "every partition states its type in the table of the partitions";
    outcome = {
      data = text_presence bios_text "type=${data_type}";
      bios_boot = text_presence bios_text "type=${boot_code_type}";
    };
    expectation = {
      data = true;
      bios_boot = true;
    };
  }
  {
    name = "a bootloader with an installation writes its code into the disk";
    outcome = {
      installation = text_presence bios_text "grub-bios-installation disk.raw ";
      plain = text_presence ext4_text "installation";
    };
    expectation = {
      installation = true;
      plain = false;
    };
  }
  {
    name = "a bootloader with an installation needs a partition of boot_code";
    outcome = descriptions (
      bios_arguments // { partitions.root = bios_partitions.root; }
    );
    expectation = [
      (
        "system.storage.disks: expected a partition of the purpose boot_code "
        + "in the pool system for the bootloader, found none"
      )
    ];
  }
]
