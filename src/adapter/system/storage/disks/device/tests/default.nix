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
  data_type = "0fc63daf-8483-4772-8e79-3d69d8477de4";
  ext4_root = {
    position = 1;
    type = data_type;
    filesystem = {
      adapter = "ext4";
      adapters.ext4.uuid = "3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b";
    };
  };
  system_partition = {
    position = 0;
    size = "300M";
    type = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b";
    filesystem = {
      adapter = "vfat";
      mount_point = "/efi";
      options = [ "umask=0077" ];
    };
  };
  system_settings.efi_system = {
    pool = "system";
    partition = "efi";
  };
  machine =
    {
      partitions ? {
        root = ext4_root;
      },
      roles ? [ "first" ],
      firmware ? "libreboot",
      bootloader ? "grub_libreboot",
      bootloader_settings ? { },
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
        startup.bootloader = {
          adapter = bootloader;
          adapters.${bootloader} = bootloader_settings;
        };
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
          };
          disks.adapter = "device";
        }
        // unlocking;
      };
      flavors = {
        default_flavor = "console";
        console = flavor;
      };
    };
  descriptions_of = result: map cymenixos.error.description result.errors;
  descriptions = arguments: descriptions_of (machine arguments);
  storage_document =
    (machine { }).outcome.interfaces."system.storage.disks".storage;
  uefi_document =
    (machine {
      firmware = "uefi";
      bootloader = "grub_efi";
      bootloader_settings = system_settings;
      partitions = {
        efi = system_partition;
        root = ext4_root;
      };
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
      type = data_type;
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
  nested_machine =
    { vault_volumes, root_volume }:
    platform.machine {
      system = {
        users.adapter = "account_database";
        hardware = {
          disks.first.serial = "S6B0NL0W000001";
          firmware.platform.adapter = "uefi";
          processor.adapter = "amd";
        };
        startup.bootloader = {
          adapter = "grub_efi";
          files.mount_point = "/boot";
          adapters.grub_efi = system_settings;
        };
        storage = {
          adapter = "linux";
          root = {
            pool = "system";
            partition = "disk";
            volume = root_volume;
          };
          pools.system = {
            adapter = "gpt";
            disks = [ "first" ];
            partitions.efi = system_partition;
            partitions.disk = {
              position = 1;
              type = data_type;
              subpool = {
                adapter = "lvm";
                name = "system";
                volumes = {
                  files = {
                    size = "4G";
                    growth = {
                      reserve = "1G";
                      step = "1G";
                    };
                    filesystem = {
                      adapter = "vfat";
                      mount_point = "/boot";
                      adapters.vfat.volume_identifier = "1A2B-3C4D";
                    };
                  };
                  vault = {
                    size = "80%";
                    encryption = "ciphertext";
                    subpool = {
                      adapter = "zfs";
                      name = "vault";
                      volumes = vault_volumes;
                    };
                  };
                };
              };
            };
          };
          disks.adapter = "device";
          unlocking = {
            adapter = "cryptsetup";
            factors.phrase.adapter = "passphrase";
            policy = cymenixos.authentication.factor "phrase";
          };
        };
      };
      flavors = {
        default_flavor = "console";
        console = flavor;
      };
    };
  dataset = mount_point: {
    filesystem = {
      adapter = "zfs";
      inherit mount_point;
    };
  };
  nested_volumes = {
    root.filesystem.adapter = "zfs";
    nix = dataset "/nix";
    persist = dataset "/persist";
  };
  nested_outcome =
    (nested_machine {
      vault_volumes = nested_volumes;
      root_volume = "root";
    }).outcome;
  nested_storage = builtins.fromJSON (
    builtins.unsafeDiscardStringContext
      nested_outcome.interfaces."system.storage.disks".storage.text
  );
  nested_partition = builtins.head (
    builtins.tail (builtins.head nested_storage.pools).partitions
  );
  volume_by_name =
    volumes: name:
    builtins.head (builtins.filter (volume: volume.name == name) volumes);
  nested_vault = volume_by_name nested_partition.subpool.volumes "vault";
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
    name = "an encrypted volume of LVM opens by its place, with its subpool of ZFS below it";
    outcome = {
      inherit (nested_vault) device openings;
      nested_volumes = map (volume: volume.name) nested_vault.subpool.volumes;
      root_device = (volume_by_name nested_vault.subpool.volumes "root").device;
    };
    expectation = {
      device = "/dev/mapper/system-vault";
      openings = [
        {
          mapper_name = "system-disk-vault";
          device = "/dev/mapper/system-disk-vault";
        }
      ];
      nested_volumes = [
        "nix"
        "persist"
        "root"
      ];
      root_device = "vault/root";
    };
  }
  {
    name = "the unlocking of a machine opens an encrypted volume of any depth by its place";
    outcome = nested_outcome.interfaces."system.storage.unlocking".devices;
    expectation."system.disk.vault" = [
      {
        path = "/dev/mapper/system-disk-vault";
        step = "unlocking system-disk-vault";
        firmware_drivers = null;
        boot_device = null;
      }
    ];
  }
  {
    name = "a root and a volume growing without a limit settle at any depth";
    outcome =
      map cymenixos.error.description
        (nested_machine {
          vault_volumes = nested_volumes;
          root_volume = "root";
        }).outcome.errors;
    expectation = [ ];
  }
  {
    name = "an encrypted dataset and a subpool below a dataset are errors";
    outcome = descriptions_of (nested_machine {
      vault_volumes = nested_volumes // {
        home = dataset "/home" // {
          encryption = "ciphertext";
          subpool = {
            adapter = "lvm";
            name = "inner";
            volumes.scratch.size = "1G";
          };
        };
      };
      root_volume = "root";
    });
    expectation = [
      (
        "system.storage: expected a subpool below a volume that is a block device, "
        + "found the subpool below the dataset system.disk.vault.home"
      )
      (
        "system.storage.pools.system.partitions.disk.subpool.volumes.vault.subpool.volumes.home."
        + "encryption: expected plaintext, since a dataset is no block device, found ciphertext"
      )
    ];
  }
  {
    name = "a ciphertext partition without an unlocking is an error of its delivery";
    outcome = descriptions {
      partitions = vault_partitions // {
        vault = vault_partitions.vault // {
          size = "1G";
        };
      };
    };
    expectation = [
      (
        "system.storage.pools.system.contributions[0]: contribution lost, "
        + "no reachable node of port system.storage.unlocking"
      )
    ];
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
    name =
      "a file system of a partition on a pool of several disks is written on every copy, as an"
      + " EFI system partition needs it";
    outcome =
      let
        document =
          (machine {
            roles = [
              "first"
              "second"
            ];
          }).outcome.interfaces."system.storage.disks".storage;
        storage = builtins.fromJSON (builtins.unsafeDiscardStringContext document.text);
      in
      (builtins.head (builtins.head storage.pools).partitions)
      .file_system.replication;
    expectation = "every";
  }
  {
    name = "a file system no adapter installs on a device is an error";
    outcome = descriptions {
      partitions.root = {
        position = 1;
        type = data_type;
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
    name =
      "the EFI system partition the machine declares has its vfat, and grub_efi names it for its"
      + " tree";
    outcome = {
      inherit (uefi_system_partition) name number;
      inherit (uefi_system_partition.file_system) replication mount_points;
      creation = builtins.match ".*/bin/vfat-creation" uefi_creation;
      tree = builtins.match ".*-grub-efi-system-tree" uefi_storage.boot_code.efi_system.tree;
      inherit (uefi_storage.boot_code.efi_system) pool partition;
    };
    expectation = {
      name = "efi";
      number = 1;
      replication = "first";
      mount_points = [ "/efi" ];
      creation = [ ];
      tree = [ ];
      pool = "system";
      partition = "efi";
    };
  }
]
