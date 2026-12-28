{ cymenixos, platform, ... }:
let
  inherit (builtins) match;
  inherit (cymenixos) authentication;
  unlocking_node =
    unlocking: if unlocking == null then { } else { inherit unlocking; };
  bios_partition = {
    position = 0;
    size = "1M";
  };
  system_partition = {
    position = 0;
    size = "300M";
    filesystem = {
      adapter = "vfat";
      mount_point = "/efi";
      options = [ "umask=0077" ];
    };
  };
  bios_location = {
    pool = "system";
    partition = "bios_boot";
  };
  system_location = {
    pool = "system";
    partition = "efi";
  };
  flavor = {
    startup = {
      kernel.adapter = "linux";
      initramfs.adapter = "cpio";
      init.adapter = "runit";
    };
    base = {
      userland.adapter = "gnu";
      logging.adapter = "svlogd";
    };
    security.authentication.stack.adapter = "linux_pam";
    security.secrets.adapter = [ "age" ];
    session.login = {
      adapter = "agetty";
      adapters.agetty.terminals = [ "ttyS0" ];
    };
    identity.host_name = {
      adapter = "linux";
      name = "cymenixos";
    };
    virtualization.hardware.adapter = [ "qemu" ];
  };
  root_partition = {
    pool = "system";
    partition = "root";
  };
  ext4_root = {
    position = 1;
    filesystem = {
      adapter = "ext4";
      adapters.ext4.uuid = "3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b";
    };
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
      bootloader_settings ? { },
      boot_files ? { },
      unlocking ? null,
      pool_adapter ? "gpt",
    }:
    platform.machine {
      system = {
        platform.adapter = "linux";
        users.adapter = "account_database";
        hardware = {
          disks.system.serial = "cymenixos-system";
          firmware.platform.adapter = firmware;
          processor.adapter = "amd";
        };
        startup.bootloader = {
          adapter = bootloader;
          adapters.${bootloader} = bootloader_settings // boot_files;
        };
        storage = {
          adapter = "linux";
          inherit root;
          pools.system = {
            adapter = pool_adapter;
            disks = roles;
            inherit partitions;
          };
          disks.adapter = "image";
        }
        // unlocking_node unlocking;
      };
      flavors = {
        default_flavor = "console";
        console = flavor;
      };
    };
  descriptions =
    arguments: map cymenixos.error.description (machine arguments).errors;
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
        adapters.btrfs = {
          inherit subvolumes;
          uuid = "3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b";
        };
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
  bios_arguments = {
    firmware = "bios";
    bootloader = "grub_bios";
    bootloader_settings.bios_boot = bios_location;
    partitions = {
      bios_boot = bios_partition;
      root = ext4_root;
    };
  };
  bios_text = writer_text bios_arguments;
  uefi_text = writer_text {
    firmware = "uefi";
    bootloader = "grub_efi";
    bootloader_settings.efi_system = system_location;
    partitions = {
      efi = system_partition;
      root = ext4_root;
    };
  };
  limine_arguments = {
    firmware = "bios";
    bootloader = "limine";
    bootloader_settings = {
      efi_system = system_location;
      bios_boot = bios_location;
    };
    boot_files.files = {
      directory = "/boot/cymenixos";
      mount_point = "/boot";
    };
    partitions = {
      bios_boot = bios_partition;
      efi = system_partition // {
        position = 1;
      };
      boot = {
        position = 2;
        size = "160M";
        filesystem = {
          adapter = "vfat";
          mount_point = "/boot";
          adapters.vfat.volume_identifier = "1A2B-3C4D";
        };
      };
      root = ext4_root // {
        position = 3;
      };
    };
  };
  limine_text = writer_text limine_arguments;
  installation_pattern = "bios-installation disk.raw \"[$]core_start\" \"[$]core_sectors\" 1";
  root_volume = {
    root = {
      position = 1;
      subpool = {
        adapter = "lvm";
        name = "system";
        volumes.root = {
          size = "1G";
          filesystem = {
            adapter = "ext4";
            adapters.ext4.uuid = "3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b";
          };
        };
      };
    };
  };
  volume_arguments = {
    partitions = root_volume;
    root = root_partition // {
      volume = "root";
    };
  };
  volume_text = writer_text volume_arguments;
  encrypted_arguments = {
    partitions.root = ext4_root // {
      encryption = true;
    };
    unlocking = {
      adapter = "cryptsetup";
      factors = {
        key = {
          adapter = "key_file";
          adapters.key_file = {
            path = "/luks.key";
            source = "/persist/luks.key";
          };
        };
        phrase.adapter = "passphrase";
      };
      policy = authentication.disjunction [
        (authentication.factor "key")
        (authentication.factor "phrase")
      ];
    };
  };
  encrypted_text = writer_text encrypted_arguments;
  entire_disk_arguments = encrypted_arguments // {
    pool_adapter = "entire_disk";
  };
  entire_disk_text = writer_text entire_disk_arguments;
  location_pattern =
    "root_start=0\n"
    + "root_sectors=[$][(][(][$][(]stat --format %s disk[.]raw[)] / 512[)][)]\n";
  interfaces = (machine { }).outcome.interfaces;
  image = import ../. {
    cymenixos = cymenixos // {
      ports.system.storage.disks.key = "system.storage.disks";
    };
  };
  file_system_key = "system.storage.pools.system.partitions.root.filesystem";
  xfs_errors =
    map cymenixos.error.description
      (image.implementation {
        dependencies = {
          storage = interfaces."system.storage";
          disks.entries.system.serial = "cymenixos-system";
          pools.system = interfaces."system.storage.pools.system";
          partition_file_systems."system.root" = interfaces.${file_system_key} // {
            writer = null;
            format = "xfs";
          };
          volume_file_systems = { };
          subpools = { };
          unlocking = null;
          bootloader = interfaces."system.startup.bootloader";
          kernels.console = interfaces."flavors.console.startup.kernel";
          initramfs.console = interfaces."flavors.console.startup.initramfs";
          flavors.settings.default_flavor = "console";
        };
      }).errors;
in
[
  {
    name = "a root partition of ext4 is written under fakeroot by the writer of ext4";
    outcome = {
      errors = descriptions { };
      creation = ext4_presence (
        ''truncate --size "\$content_bytes" content.raw''
        + "\nfakeroot -- /nix/store/[a-z0-9]+-ext4-writer/bin/ext4-writer "
        + ''"\$root" content.raw''
      );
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
        medium = "fixed_disk";
      }
    ];
  }
  {
    name = "the writer writes the generation it receives into the menu";
    outcome = {
      activation = ext4_presence "init=@generation@/flavors/console/activation";
      creation = ext4_presence "s[|]@generation@[|][$]generation_location[|]g";
      boot = ext4_presence "/boot/cymenixos/[$]generation_name/console";
    };
    expectation = {
      activation = true;
      creation = true;
      boot = true;
    };
  }
  {
    name =
      "the writer runs the program of its fifth argument with the tree of the "
      + "root before it writes the file system";
    outcome = ext4_presence (
      ''preparation_program="[$][{]5-[}]"''
      + "\n"
      + ''if [[] -n "[$]preparation_program" []]; then''
      + "\n"
      + "  \"[$]preparation_program\" \"[$]root\""
      + "\nfi\n"
      + "echo \"disk-writer: writing file system\""
      + "\ntruncate --size"
    );
    expectation = true;
  }
  {
    name =
      "the writer copies a partition in large blocks to its exact byte and leaves its empty"
      + " blocks out, onto a disk it creates anew, so no older content remains in a block left out";
    outcome = {
      root = ext4_presence (
        "dd if=content.raw of=disk.raw bs=1M oflag=seek_bytes "
        + ''seek="[$][(][(]root_start [*] 512[)][)]" ''
        + "[\\]\n *conv=notrunc,sparse status=none"
      );
      creation = ext4_presence "rm --force disk.raw\ntruncate --size \"[$]size\" disk.raw";
      sector_copy = ext4_presence "dd if=[a-z.]+ of=disk.raw bs=512";
    };
    expectation = {
      root = true;
      creation = true;
      sector_copy = false;
    };
  }
  {
    name = "a root whose file system states no writer is an error";
    outcome = xfs_errors;
    expectation = [
      "adapter: expected a root file system that states its writer, found xfs"
    ];
  }
  {
    name = "a root partition of btrfs is written by the writer of btrfs";
    outcome = btrfs_presence (
      "fakeroot -- /nix/store/[a-z0-9]+-btrfs-writer/bin/btrfs-writer "
      + ''"\$root" content.raw''
    );
    expectation = true;
  }
  {
    name = "the image names no tool of a format";
    outcome = {
      ext4 = ext4_presence "mke2fs|mkfs[.]btrfs|mksquashfs";
      btrfs = btrfs_presence "mke2fs|mkfs[.]btrfs|mksquashfs";
    };
    expectation = {
      ext4 = false;
      btrfs = false;
    };
  }
  {
    name = "a root on a subvolume is written by the writer of btrfs";
    outcome = descriptions {
      partitions = btrfs_root { system.mount_point = "/"; };
    };
    expectation = [ ];
  }
  {
    name = "a root on the only volume of a subpool is written into it by its writer";
    outcome = {
      errors = descriptions volume_arguments;
      volume = text_presence volume_text (
        "volume_bytes=[$][(][(]content_bytes - 5242880[)][)]\n.*"
        + "fakeroot -- [^ ]+/bin/ext4-writer \"[$]root\" volume.raw\n.*"
        + "/nix/store/[a-z0-9]+-lvm-writer/bin/lvm-writer content.raw root "
        + "volume.raw"
      );
    };
    expectation = {
      errors = [ ];
      volume = true;
    };
  }
  {
    name = "a root on a subpool with a further volume is an error";
    outcome = descriptions (
      volume_arguments
      // {
        partitions = root_volume // {
          root = root_volume.root // {
            subpool = root_volume.root.subpool // {
              volumes = root_volume.root.subpool.volumes // {
                home.size = "1G";
              };
            };
          };
        };
      }
    );
    expectation = [
      (
        "system.storage.disks.adapter: expected a subpool whose only volume is "
        + "the root, found the volumes home, root"
      )
    ];
  }
  {
    name = "an encrypted root is formatted with a key the writer writes at its source";
    outcome = {
      errors = descriptions encrypted_arguments;
      key = text_presence encrypted_text (
        "head --bytes 64 /dev/urandom > unlocking.key\n"
        + "install -D --mode 0400 unlocking.key \"[$]root/persist/luks.key\""
      );
      encryption = text_presence encrypted_text (
        "content_bytes=[$][(][(]partition_bytes - 33554432[)][)]\n.*"
        + "truncate --size \"[$]partition_bytes\" content.raw\n"
        + "/nix/store/[a-z0-9]+-luks-writer/bin/luks-writer content.raw "
        + "unlocking.key \"[$]passphrase_file\"\n"
      );
      archive = text_presence encrypted_text (
        "/nix/store/[a-z0-9]+-early-archive-writer/bin/early-archive-writer "
        + "\"[$]root\"\ncp \"[$]root/boot/cymenixos/early_files/initramfs.cpio\" "
        + "early_files.cpio"
      );
      inherit (disks_interface encrypted_arguments) early_archive;
    };
    expectation = {
      errors = [ ];
      key = true;
      encryption = true;
      archive = true;
      early_archive = "early_files.cpio";
    };
  }
  {
    name = "an encrypted root on an entire disk spans the disk from its first sector";
    outcome = {
      errors = descriptions entire_disk_arguments;
      location = text_presence entire_disk_text location_pattern;
      partx = text_presence entire_disk_text "partx";
      encryption = text_presence entire_disk_text "luks-writer content.raw";
    };
    expectation = {
      errors = [ ];
      location = true;
      partx = false;
      encryption = true;
    };
  }
  {
    name = "an encrypted root whose policy reads no file is an error";
    outcome = descriptions (
      encrypted_arguments
      // {
        unlocking = encrypted_arguments.unlocking // {
          policy = authentication.factor "phrase";
        };
      }
    );
    expectation = [
      (
        "system.storage.disks.adapter: expected an unlocking whose policy names a "
        + "factor read from a file, found a policy whose factors no writer of a "
        + "disk can fill"
      )
    ];
  }
  {
    name = "a root whose partition has no file system is an error";
    outcome = descriptions { partitions.root.position = 1; };
    expectation = [
      "system.storage.disks: root partition root has no file system"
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
        "system.storage.root.partition: collection of port "
        + "system.storage.pools.(pool).partitions.(partition) has no entry "
        + "vault"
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
        "system.storage.pools.system.disks[1]: collection of port "
        + "system.hardware.disks.(disk) has no entry data"
      )
    ];
  }
  {
    name = "a pool of the root without a disk is an error";
    outcome = descriptions { roles = [ ]; };
    expectation = [
      "system.storage.disks: root pool system has no disk"
    ];
  }
  {
    name = "the writer writes the table of the pool with the creation of its disk";
    outcome = text_presence ext4_text "cymenixos table /nix/store/[^ ]*-table[.]json disk[.]raw";
    expectation = true;
  }
  {
    name = "a bootloader with an installation writes its code into the disk";
    outcome = {
      installation = text_presence bios_text "grub-${installation_pattern}";
      plain = text_presence ext4_text "installation";
    };
    expectation = {
      installation = true;
      plain = false;
    };
  }
  {
    name = "a bootloader for the BIOS needs the BIOS boot partition it names";
    outcome = descriptions (bios_arguments // { partitions.root = ext4_root; });
    expectation = [
      (
        "system.storage.disks: the bootloader names the partition bios_boot of the pool"
        + " system, which is not declared"
      )
    ];
  }
  {
    name = "the EFI system partition receives the tree of grub_efi and is written as vfat";
    outcome = {
      tree = text_presence uefi_text "grub-efi-system-tree/[.] \"[$]root/efi/\"";
      partition = text_presence uefi_text "writing /efi";
      writer = text_presence uefi_text "vfat-writer extra_tree extra[.]raw";
    };
    expectation = {
      tree = true;
      partition = true;
      writer = true;
    };
  }
  {
    name = "limine fills both boot partitions and the boot files on their own vfat";
    outcome = {
      bios = text_presence limine_text "limine-${installation_pattern}";
      efi = text_presence limine_text "limine-trees/efi_system/[.] \"[$]root/efi/\"";
      boot = text_presence limine_text "limine-trees/boot/[.] \"[$]root/boot/\"";
      partition = text_presence limine_text "writing /boot";
    };
    expectation = {
      bios = true;
      efi = true;
      boot = true;
      partition = true;
    };
  }
  {
    name = "boot files of limine on ext4 are a mismatch, since limine reads FAT alone";
    outcome =
      map (entry: entry.variant)
        (machine (limine_arguments // { boot_files = { }; })).errors;
    expectation = [ "type_mismatch" ];
  }
]
