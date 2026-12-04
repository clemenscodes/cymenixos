{ cymenixos, platform, ... }:
let
  flavor = {
    startup = {
      kernel.adapter = "linux";
      initramfs.adapter = "cpio";
      init.adapter = "runit";
    };
    base = {
      hierarchy.adapter = "linux";
      userland.adapter = "busybox";
      logging.adapter = "svlogd";
    };
    identity.host_name = {
      adapter = "linux";
      name = "cymenixos";
    };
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
      roles ? [ "first" ],
      firmware ? "libreboot",
      bootloader ? "grub_libreboot",
      pool_firmware ? { },
      unlocking ? { },
    }:
    platform.machine {
      system = {
        users.adapter = "account_database";
        hardware = {
          disks = {
            first.serial = "S6B0NL0W000001";
            second.serial = "S6B0NL0W000002";
          };
          firmware.platform.adapter = firmware;
          processor.adapter = "amd";
        };
        startup.bootloader.adapter = bootloader;
        storage = {
          adapter = "linux";
          root = {
            pool = "system";
            partition = "root";
          };
          pools.system = {
            adapter = "gpt";
            disks = roles;
            inherit partitions;
          }
          // pool_firmware;
          disks.adapter = "device";
        }
        // unlocking;
      };
      flavors = {
        default_flavor = "console";
        console = flavor;
      };
    };
  descriptions =
    arguments: map cymenixos.error.description (machine arguments).errors;
  storage_document =
    (machine { }).outcome.interfaces."system.storage.disks".storage;
  uefi_document =
    (machine {
      firmware = "uefi";
      bootloader = "grub_efi";
      pool_firmware.firmware.adapter = "uefi";
    }).outcome.interfaces."system.storage.disks".storage;
  uefi_storage = builtins.fromJSON (
    builtins.unsafeDiscardStringContext uefi_document.text
  );
  uefi_pool = builtins.head uefi_storage.pools;
  uefi_system_partition = builtins.head uefi_pool.partitions;
  uefi_creation = uefi_system_partition.file_system.tools.creation;
  key_unlocking.unlocking = {
    adapter = "cryptsetup";
    factors.machine = {
      adapter = "key_file";
      adapters.key_file = {
        path = "/unlocking/key";
        source = "/var/lib/unlocking/key";
      };
    };
    policy = cymenixos.authentication.factor "machine";
  };
  vault_partitions = {
    root = ext4_root // {
      position = 2;
    };
    vault = {
      position = 1;
      encryption = "ciphertext";
      filesystem = {
        adapter = "ext4";
        mount_point = "/vault";
      };
    };
  };
  key_descriptions = descriptions {
    partitions = vault_partitions;
    unlocking = key_unlocking;
  };
  secret_presence =
    description:
    builtins.match ".*early files on the plaintext file system system.root.*" description
    != null;
in
[
  {
    name =
      "a key in the early files with the boot files on a plaintext partition is an error, "
      + "since whoever reads the disk reads the key";
    outcome = builtins.any secret_presence key_descriptions;
    expectation = true;
  }
  {
    name = "a machine whose disks are devices states its storage as a document";
    outcome = storage_document.name;
    expectation = "storage.json";
  }
  {
    name = "a machine whose disks are devices writes no image";
    outcome = (machine { }).outcome.interfaces."system.storage.disks".writer;
    expectation = null;
  }
  {
    name = "a pool of several disks with a file system on a partition is an error";
    outcome = descriptions {
      roles = [
        "first"
        "second"
      ];
    };
    expectation = [
      (
        "system.storage.disks.adapter: expected a pool of several disks whose "
        + "partitions contain subpools alone, found the partitions root of the pool system"
      )
    ];
  }
  {
    name = "a file system no adapter installs on a device is an error";
    outcome = descriptions {
      partitions.root = {
        position = 1;
        filesystem.adapter = "squashfs";
      };
    };
    expectation = [
      (
        "system.storage.disks.adapter: expected a file system whose adapter "
        + "installs it on a device, found the file system system.root"
      )
    ];
  }
  {
    name = "the document names the disks, the root pool and the table of every role";
    outcome = {
      inherit (uefi_storage) root_pool;
      disks = map (disk: disk.serial) uefi_storage.disks;
      roles = map (table: table.role) uefi_pool.tables;
      scheme = (builtins.head uefi_pool.tables).table.table;
    };
    expectation = {
      root_pool = "system";
      disks = [
        "S6B0NL0W000001"
        "S6B0NL0W000002"
      ];
      roles = [ "first" ];
      scheme = "gpt";
    };
  }
  {
    name = "the EFI system partition has vfat on every copy and grub_efi fills it";
    outcome = {
      inherit (uefi_system_partition) name number;
      inherit (uefi_system_partition.file_system) replication mount_points;
      creation = builtins.match ".*/bin/vfat-creation" uefi_creation;
      tree = builtins.match ".*-grub-efi-system-tree" uefi_storage.boot_code.efi_system;
    };
    expectation = {
      name = "efi_system";
      number = 1;
      replication = "every";
      mount_points = [ "/efi" ];
      creation = [ ];
      tree = [ ];
    };
  }
]
