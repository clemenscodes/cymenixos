{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    fromJSON
    head
    ;
  inherit (cymenixos.storage) identifiers firmware_partitions;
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
      base.hierarchy.key = "flavors.(flavor).base.hierarchy";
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
    identifiers.partition {
      inherit serial partition;
      pool = "system";
    };
  plaintext = {
    position = 1;
    size = "100%";
    encryption = "plaintext";
    preservation = null;
  };
  ciphertext = {
    position = 2;
    size = "100G";
    encryption = "ciphertext";
    preservation = null;
  };
  outcome =
    {
      partition_reference ? "identifier",
      roles ? [ "system" ],
      firmware ? null,
      partitions,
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
        inherit firmware;
      };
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
  record_name = record: record.name;
  uefi_firmware.partitions = [ firmware_partitions.efi_system ];
  hybrid_firmware.partitions = [
    firmware_partitions.bios_boot
    firmware_partitions.efi_system
  ];
  uefi_pool = outcome {
    firmware = uefi_firmware;
    partitions.root = plaintext;
  };
  foreign_system = {
    position = 1;
    size = "100%";
    encryption = "plaintext";
    preservation = {
      identifier = "6f1e2a7c-3b4d-4e5f-8a9b-0c1d2e3f4a5b";
      kind = "efi_system";
    };
  };
  shared_pool = outcome {
    firmware = uefi_firmware;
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
      "a gpt belongs to the pools and reaches the unlocking, the initramfs, the hierarchy "
      + "and the bootloader";
    outcome = {
      port = gpt.port.key;
      inherit (gpt) name;
      receivers = map (receiver: receiver.key) gpt.receivers;
    };
    expectation = {
      port = "system.storage.pools.(pool)";
      name = "gpt";
      receivers = [
        "system.storage.unlocking"
        "flavors.(flavor).startup.initramfs"
        "flavors.(flavor).base.hierarchy"
        "system.startup.bootloader"
      ];
    };
  }
  {
    name = "the partitions of a pool follow the order of their positions and are numbered from 1";
    outcome = map (record: {
      inherit (record) name number;
    }) encrypted_pair.interface.partitions;
    expectation = [
      {
        name = "vault";
        number = 1;
      }
      {
        name = "root";
        number = 2;
      }
    ];
  }
  {
    name = "a partition record states its kind, size, ownership and the identifier of every copy";
    outcome = head (outcome { partitions.root = plaintext; }).interface.partitions;
    expectation = {
      name = "root";
      position = 1;
      number = 1;
      size = "100%";
      kind = "data";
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
        step = null;
        firmware_drivers = [ ];
      };
      vault = {
        path = "PARTUUID=${identifier first_serial "vault"}";
        step = null;
        firmware_drivers = [ ];
      };
    };
  }
  {
    name = "the firmware uefi puts the EFI system partition before every partition of the owner";
    outcome = map (record: {
      inherit (record)
        name
        kind
        size
        number
        ;
    }) uefi_pool.interface.partitions;
    expectation = [
      {
        name = "efi_system";
        kind = "efi_system";
        size = "300M";
        number = 1;
      }
      {
        name = "root";
        kind = "data";
        size = "100%";
        number = 2;
      }
    ];
  }
  {
    name = "the firmware hybrid adds the BIOS boot partition and then the EFI system partition";
    outcome =
      map record_name
        (outcome {
          firmware = hybrid_firmware;
          partitions.root = plaintext;
        }).interface.partitions;
    expectation = [
      "bios_boot"
      "efi_system"
      "root"
    ];
  }
  {
    name = "the EFI system partition has vfat at /efi, which the activation mounts";
    outcome =
      let
        file_system = uefi_pool.interface.file_systems.efi_system;
        mount_contribution = elemAt uefi_pool.contributions 1;
      in
      {
        inherit (file_system) format mount_point device;
        receiver = mount_contribution.receiver.key;
        step = (head mount_contribution.value.steps.start).name;
      };
    expectation = {
      format = "vfat";
      mount_point = "/efi";
      device = "PARTUUID=${identifier first_serial "efi_system"}";
      receiver = "flavors.(flavor).base.hierarchy";
      step = "mount /efi";
    };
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
            firmware = null;
          };
        };
      in
      {
        errors = map cymenixos.error.description result.errors;
        inherit (result) contributions;
      };
    expectation = {
      errors = [
        (
          "disks[1]: collection of port system.hardware.disks.(disk) has no "
          + "entry spare"
        )
      ];
      contributions = [ ];
    };
  }
  {
    name = "a pool of plaintext partitions without a firmware contributes nothing";
    outcome = (outcome { partitions.root = plaintext; }).contributions;
    expectation = [ ];
  }
  {
    name = "the ciphertext partitions alone reach the unlocking";
    outcome = map (contribution: {
      receiver = contribution.receiver.key;
      inherit (contribution) value;
    }) encrypted_pair.contributions;
    expectation = [
      {
        receiver = "system.storage.unlocking";
        value.places = [
          {
            place = [
              "system"
              "vault"
            ];
            copies = [
              {
                role = "system";
                device = {
                  path = "/dev/disk/by-partuuid/${identifier first_serial "vault"}";
                  step = null;
                };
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
    name = "a partition named as one its firmware adds is a type mismatch";
    outcome = error_variants (outcome {
      firmware = uefi_firmware;
      partitions.efi_system = plaintext;
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a foreign EFI system partition keeps its identifier and replaces the firmware one";
    outcome = {
      partitions = map (record: {
        inherit (record)
          name
          kind
          ownership
          identifier
          ;
      }) shared_pool.interface.partitions;
      mount_point = shared_pool.interface.file_systems.windows.mount_point;
    };
    expectation = {
      partitions = [
        {
          name = "windows";
          kind = "efi_system";
          ownership = "foreign";
          identifier = "6f1e2a7c-3b4d-4e5f-8a9b-0c1d2e3f4a5b";
        }
        {
          name = "root";
          kind = "data";
          ownership = "system";
          identifier = identifier first_serial "root";
        }
      ];
      mount_point = "/efi";
    };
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
          inherit (partition) name kind preservation;
        }) description.partitions;
      };
    expectation = {
      table = "gpt";
      reference = "identifier";
      partitions = [
        {
          name = "windows";
          kind = "efi_system";
          preservation = "foreign";
        }
        {
          name = "root";
          kind = "data";
          preservation = "creation";
        }
      ];
    };
  }
]
