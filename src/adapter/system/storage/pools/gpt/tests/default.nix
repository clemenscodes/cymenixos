{ cymenixos, ... }:
let
  inherit (builtins)
    fromJSON
    head
    ;
  disk_identifiers =
    cymenixos.tree.families."system/storage/pools/disk_identifiers";
  data_type = "0fc63daf-8483-4772-8e79-3d69d8477de4";
  system_type = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b";
  ports = {
    system = {
      hardware.disks.key = "system.hardware.disks.(disk)";
      startup.bootloader.key = "system.startup.bootloader";
      storage = {
        pools = {
          key = "system.storage.pools.(pool)";
          dependencies = { };
        };
        unlocking = {
          key = "system.storage.unlocking";
          dependencies = { };
        };
      };
    };
    flavors = {
      startup.initramfs.key = "flavors.(flavor).startup.initramfs";
    };
  };
  lib = {
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
    optionalString = condition: text: if condition then text else "";
    concatMap = function: elements: builtins.concatLists (map function elements);
    concatMapStrings =
      function: elements: builtins.concatStringsSep "" (map function elements);
    toUpper = _: "EFI_SYSTEM";
  };
  gpt = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit lib;
        coreutils = "/coreutils";
        dosfstools = "/dosfstools";
        mtools = "/mtools";
        util-linux = "/util-linux";
        writeShellApplication = program: "/${program.name}\n${program.text}";
        writeText = _: text: "<<${text}>>";
      };
    };
  };
  first_serial = "S6B0NL0W000001";
  second_serial = "S6B0NL0W000002";
  identifier =
    serial: partition:
    disk_identifiers.partition {
      inherit serial partition;
      pool = "system";
    };
  plaintext = {
    position = 1;
    size = "100%";
    encryption = false;
    preservation = null;
  };
  ciphertext = {
    position = 2;
    size = "100G";
    encryption = true;
    preservation = null;
  };
  system_partition = {
    position = 1;
    size = "300M";
    encryption = false;
    preservation = null;
  };
  outcome =
    {
      partition_reference ? "identifier",
      roles ? [ "system" ],
      partitions,
      boot_locations ? [ ],
    }:
    gpt.implementation {
      settings = { inherit partition_reference; };
      node.disks = roles;
      entries.pool = "system";
      dependencies = {
        disks.entries = {
          system.serial = first_serial;
          data.serial = second_serial;
        };
        partitions.entries = partitions;
        realizations.boot_partitions = map (value: { inherit value; }) boot_locations;
      };
    };
  system_location = partition: {
    efi_system = {
      pool = "system";
      inherit partition;
    };
    bios_boot = null;
  };
  encrypted_pair = outcome {
    partitions = {
      vault = ciphertext // {
        position = 1;
      };
      root = plaintext // {
        position = 2;
      };
    };
  };
  system_pool = outcome {
    boot_locations = [ (system_location "efi") ];
    partitions = {
      efi = system_partition;
      root = plaintext // {
        position = 2;
      };
    };
  };
  foreign_system = system_partition // {
    preservation.identifier = "6f1e2a7c-3b4d-4e5f-8a9b-0c1d2e3f4a5b";
  };
  shared_pool = outcome {
    boot_locations = [ (system_location "windows") ];
    partitions = {
      windows = foreign_system;
      root = plaintext // {
        position = 2;
      };
    };
  };
  error_variants = result: map (entry: entry.variant) result.errors;
in
[
  {
    name =
      "a gpt retains no code of a bootloader in a gap, so a location of the BIOS boot without a"
      + " partition is an error";
    outcome = error_variants (outcome {
      partitions.root = plaintext;
      boot_locations = [
        {
          efi_system = null;
          bios_boot = {
            pool = "system";
            partition = null;
          };
        }
      ];
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a location of another pool leaves the types of this pool alone";
    outcome =
      map (partition: partition.type)
        (fromJSON
          (outcome {
            partitions.root = plaintext;
            boot_locations = [
              {
                efi_system = {
                  pool = "data";
                  partition = "root";
                };
                bios_boot = null;
              }
            ];
          }).interface.tables.system
        ).partitions;
    expectation = [ data_type ];
  }
  {
    name = "a gpt belongs to the pools and offers the channels unlocking and probes of linux";
    outcome = {
      port = gpt.port.key;
      inherit (gpt) name realizations kernel_interfaces;
      inherit (gpt) required_realizations;
    };
    expectation = {
      port = "system.storage.pools.(pool)";
      name = "gpt";
      realizations = [
        "unlocking"
        "probes"
      ];
      kernel_interfaces = [ "linux" ];
      required_realizations = [ "unlocking" ];
    };
  }
  {
    name = "a gpt offers the probe that links every partition of the system by its label";
    outcome = map (probe: {
      inherit (probe) name;
      arguments = map (argument: argument.text) probe.invocation.arguments;
    }) (head shared_pool.interface.realization.probes).probes;
    expectation = [
      {
        name = "partition_labels";
        arguments = [ "root" ];
      }
    ];
  }
  {
    name = "the partitions of a pool follow the order of their positions and are numbered from 1";
    outcome = map (record: {
      inherit (record) name index;
    }) encrypted_pair.interface.partitions;
    expectation = [
      {
        name = "vault";
        index = 1;
      }
      {
        name = "root";
        index = 2;
      }
    ];
  }
  {
    name = "a partition record states its size, ownership and the identifier of every copy";
    outcome = head (outcome { partitions.root = plaintext; }).interface.partitions;
    expectation = {
      name = "root";
      position = 1;
      index = 1;
      size = "100%";
      ownership = "system";
      identifiers.system = identifier first_serial "root";
      identifier = identifier first_serial "root";
    };
  }
  {
    name = "every copy of a partition on a pool of two disks has an identifier of its own";
    outcome =
      let
        record =
          head
            (outcome {
              roles = [
                "system"
                "data"
              ];
              partitions.root = plaintext;
            }).interface.partitions;
      in
      {
        inherit (record) identifiers identifier;
      };
    expectation = {
      identifiers = {
        system = identifier first_serial "root";
        data = identifier second_serial "root";
      };
      identifier = identifier first_serial "root";
    };
  }
  {
    name = "the identifier of a partition follows the serial of its disk, not only its names";
    outcome = identifier first_serial "root" == identifier second_serial "root";
    expectation = false;
  }
  {
    name =
      "every partition is a device found by the identifier of its first copy, "
      + "which the firmware sees with no driver";
    outcome = encrypted_pair.interface.devices;
    expectation = {
      root = {
        path = "PARTUUID=${identifier first_serial "root"}";
        firmware_drivers = [ ];
      };
      vault = {
        path = "PARTUUID=${identifier first_serial "vault"}";
        firmware_drivers = [ ];
      };
    };
  }
  {
    name =
      "an EFI system partition is a partition the machine declares, the bootloader names it,"
      + " the table types it, and the pool adds no partition of a firmware";
    outcome = map (partition: {
      inherit (partition) name type size;
    }) (fromJSON system_pool.interface.tables.system).partitions;
    expectation = [
      {
        name = "efi";
        type = system_type;
        size = "300M";
      }
      {
        name = "root";
        type = data_type;
        size = "100%";
      }
    ];
  }
  {
    name = "a role of the pool that no disk of the machine states is an error";
    outcome =
      let
        result = gpt.implementation {
          settings.partition_reference = "identifier";
          node.disks = [
            "system"
            "spare"
          ];
          entries.pool = "system";
          dependencies = {
            disks.entries.system.serial = first_serial;
            partitions.entries.root = plaintext;
            realizations.boot_partitions = [ ];
          };
        };
      in
      {
        errors = map cymenixos.error.description result.errors;
        unlocking = result.interface.realization.unlocking or [ ];
      };
    expectation = {
      errors = [
        (
          "disks[1]: collection of port system.hardware.disks.(disk) has no "
          + "entry spare"
        )
      ];
      unlocking = [ ];
    };
  }
  {
    name = "a pool of plaintext partitions offers nothing to the unlocking";
    outcome =
      (outcome { partitions.root = plaintext; }).interface.realization.unlocking;
    expectation = [ ];
  }
  {
    name = "the ciphertext partitions alone reach the unlocking";
    outcome = encrypted_pair.interface.realization.unlocking;
    expectation = [
      {
        locations = [
          {
            location = [
              "system"
              "vault"
            ];
            copies = [
              {
                role = "system";
                device.path = "/dev/disk/by-partuuid/${identifier first_serial "vault"}";
              }
            ];
          }
        ];
      }
    ];
  }
  {
    name = "a pool that refers to its partitions by label finds them by their names";
    outcome =
      (outcome {
        partition_reference = "label";
        partitions = { inherit ciphertext; };
      }).interface.devices.ciphertext.path;
    expectation = "PARTLABEL=ciphertext";
  }
  {
    name = "a reference by label on a pool of several disks is a type mismatch";
    outcome = error_variants (outcome {
      partition_reference = "label";
      roles = [
        "system"
        "data"
      ];
      partitions.root = plaintext;
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a size that is neither an amount nor a share is a type mismatch at the size";
    outcome =
      map (entry: entry.path)
        (outcome {
          partitions.root = plaintext // {
            size = "half";
          };
        }).errors;
    expectation = [
      [
        "partitions"
        "root"
        "size"
      ]
    ];
  }
  {
    name = "a share above 100 percent is a type mismatch";
    outcome = error_variants (outcome {
      partitions.root = plaintext // {
        size = "120%";
      };
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a partition after one that takes the rest is a type mismatch at its size";
    outcome =
      map cymenixos.error.description
        (outcome {
          partitions = {
            root = plaintext;
            home = plaintext // {
              position = 2;
              size = "8G";
            };
          };
        }).errors;
    expectation = [
      (
        "partitions.home.size: expected no partition after root, which takes the "
        + "rest, found the partition home"
      )
    ];
  }
  {
    name = "shares below 100 percent may follow each other";
    outcome = error_variants (outcome {
      partitions = {
        root = plaintext // {
          size = "33.3%";
        };
        home = plaintext // {
          position = 2;
          size = "50%";
        };
        data = plaintext // {
          position = 3;
        };
      };
    });
    expectation = [ ];
  }
  {
    name = "a foreign EFI system partition retains its identifier";
    outcome = map (record: {
      inherit (record)
        name
        ownership
        identifier
        ;
    }) shared_pool.interface.partitions;
    expectation = [
      {
        name = "windows";
        ownership = "foreign";
        identifier = "6f1e2a7c-3b4d-4e5f-8a9b-0c1d2e3f4a5b";
      }
      {
        name = "root";
        ownership = "system";
        identifier = identifier first_serial "root";
      }
    ];
  }
  {
    name = "a foreign partition on a pool of several disks is a type mismatch";
    outcome = error_variants (outcome {
      roles = [
        "system"
        "data"
      ];
      partitions.windows = foreign_system;
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the table of a disk names its scheme, its partitions and which of them are foreign";
    outcome =
      let
        description = fromJSON shared_pool.interface.tables.system;
      in
      {
        inherit (description) table reference;
        partitions = map (partition: {
          inherit (partition) name type preservation;
        }) description.partitions;
      };
    expectation = {
      table = "gpt";
      reference = "identifier";
      partitions = [
        {
          name = "windows";
          type = system_type;
          preservation = "foreign";
        }
        {
          name = "root";
          type = data_type;
          preservation = "creation";
        }
      ];
    };
  }
]
