{ cymenixos, platform, ... }:
let
  flavor = {
    security.secrets.adapter = [ "age" ];
    startup = {
      kernel.adapter = "linux";
      initramfs.adapter = "cpio";
      init.adapter = "runit";
    };
    base = {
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
    filesystem = {
      adapter = "ext4";
      adapters.ext4.uuid = "3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b";
    };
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
        platform.adapter = "linux";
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
  error_descriptions = result: map cymenixos.error.description result.errors;
  descriptions = arguments: error_descriptions (machine arguments);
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
      encryption = true;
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
    {
      vault_volumes,
      root_volume,
      storage_settings ? { },
    }:
    platform.machine {
      system = {
        platform.adapter = "linux";
        users.adapter = "account_database";
        hardware = {
          disks.first.serial = "S6B0NL0W000001";
          firmware.platform.adapter = "uefi";
          processor.adapter = "amd";
        };
        startup.bootloader = {
          adapter = "grub_efi";
          adapters.grub_efi = system_settings // {
            files.mount_point = "/boot";
          };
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
              subpool = {
                adapter = "lvm";
                name = "system";
                volumes = {
                  files = {
                    size = "4G";
                    growth = {
                      reserve = "1G";
                      increment = "1G";
                    };
                    filesystem = {
                      adapter = "vfat";
                      mount_point = "/boot";
                      adapters.vfat.volume_identifier = "1A2B-3C4D";
                    };
                  };
                  vault = {
                    size = "80%";
                    encryption = true;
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
        }
        // storage_settings;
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
    name = "an encrypted volume of LVM opens by its location, with its subpool of ZFS below it";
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
    name = "the unlocking of a machine opens an encrypted volume of any depth by its location";
    outcome = nested_outcome.interfaces."system.storage.unlocking".devices;
    expectation."system.disk.vault" = [
      {
        path = "/dev/mapper/system-disk-vault";
        firmware_drivers = null;
        boot_device = null;
        layers = [ ];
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
    name =
      "a machine whose root every start empties is an error until it persists /usr/lib, where the"
      + " installation writes the packages the machine starts from";
    outcome =
      let
        renewed_volumes = nested_volumes // {
          root.filesystem = {
            adapter = "zfs";
            adapters.zfs.lifetime = "start";
          };
        };
        renewed_machine =
          storage_settings:
          error_descriptions (nested_machine {
            vault_volumes = renewed_volumes;
            root_volume = "root";
            inherit storage_settings;
          });
        persistence = path: {
          persistence = {
            adapter = "bind_mount";
            directories = [
              {
                mode = "0755";
                inherit path;
              }
            ];
            location = {
              pool = "system";
              partition = "disk";
              volume = "persist";
            };
          };
        };
      in
      {
        absent = builtins.length (renewed_machine { });
        foreign = renewed_machine (persistence "/var/log");
        persisted = renewed_machine (persistence "/usr/lib");
      };
    expectation = {
      absent = 1;
      foreign = [
        (
          "system.storage.disks: expected /usr/lib on a file system that outlasts a start or"
          + " below a persisted directory, found the file system at /, which every start empties"
        )
      ];
      persisted = [ ];
    };
  }
  {
    name = "an encrypted dataset and a subpool below a dataset are errors";
    outcome = error_descriptions (nested_machine {
      vault_volumes = nested_volumes // {
        home = dataset "/home" // {
          encryption = true;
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
        "system.storage.pools.system.realization.unlocking: expected a selected "
        + "adapter that reads the channel unlocking, found none"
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
      inherit (uefi_system_partition) name index;
      inherit (uefi_system_partition.file_system) replication mount_points;
      creation = builtins.match ".*/bin/vfat-creation" uefi_creation;
      tree = builtins.match ".*-grub-efi-system-tree" uefi_storage.boot_code.efi_system.tree;
      inherit (uefi_storage.boot_code.efi_system) pool partition;
    };
    expectation = {
      name = "efi";
      index = 1;
      replication = "first";
      mount_points = [ "/efi" ];
      creation = [ ];
      tree = [ ];
      pool = "system";
      partition = "efi";
    };
  }
]
