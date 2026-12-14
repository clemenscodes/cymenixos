{ cymenixos, ... }:
let
  inherit (builtins)
    attrValues
    elemAt
    filter
    fromJSON
    genList
    head
    length
    ;
  ports = {
    system = {
      hardware.disks.key = "system.hardware.disks.(disk)";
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
    flavors.startup.initramfs.key = "flavors.(flavor).startup.initramfs";
  };
  lib = {
    concatMap = function: elements: builtins.concatLists (map function elements);
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
  };
  entire_disk = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit lib;
        busybox = "/busybox";
      };
    };
  };
  first_serial = "S6B0NL0W000001";
  second_serial = "S6B0NL0W000002";
  plaintext = {
    position = 1;
    size = "100%";
    encryption = false;
    preservation = null;
  };
  ciphertext = plaintext // {
    encryption = true;
  };
  outcome =
    {
      roles ? [ "first" ],
      partitions,
      boot_places ? [ ],
    }:
    entire_disk.implementation {
      node.disks = roles;
      entries.pool = "system";
      dependencies = {
        disks.entries = {
          first.serial = first_serial;
          second.serial = second_serial;
          namespace_disk = {
            serial = first_serial;
            namespace = 2;
          };
        };
        partitions.entries = partitions;
        realizations.boot_partitions = map (value: { inherit value; }) boot_places;
      };
    };
  error_paths = result: map (entry: entry.path) result.errors;
  encrypted_pair = outcome {
    roles = [
      "first"
      "second"
    ];
    partitions.vault = ciphertext;
  };
  channel_presence =
    result: channel: result.interface.realization.${channel} != [ ];
  offered_channels =
    result: filter (channel_presence result) entire_disk.realizations;
in
[
  {
    name =
      "an entire disk belongs to the pools and offers the channels unlocking, early and"
      + " probes";
    outcome = {
      port = entire_disk.port.key;
      inherit (entire_disk) name realizations kernel_interfaces;
      inherit (entire_disk) required_realizations;
    };
    expectation = {
      port = "system.storage.pools.(pool)";
      name = "entire_disk";
      realizations = [
        "unlocking"
        "early"
        "probes"
      ];
      kernel_interfaces = [ "linux" ];
      required_realizations = [ "unlocking" ];
    };
  }
  {
    name = "the single partition of an entire disk is number 1 and is named by the serial";
    outcome = head (outcome { partitions.root = plaintext; }).interface.partitions;
    expectation = {
      name = "root";
      position = 1;
      index = 1;
      size = "100%";
      ownership = "system";
      identifiers.first = first_serial;
      identifier = first_serial;
    };
  }
  {
    name = "the block device of the partition is the link of the first disk by its serial";
    outcome = (outcome { partitions.root = plaintext; }).interface.devices.root;
    expectation = {
      path = "/dev/disk/by-serial/${first_serial}";
      firmware_drivers = null;
    };
  }
  {
    name = "the link of a disk of a namespace names the serial and the namespace";
    outcome =
      (outcome {
        roles = [ "namespace_disk" ];
        partitions.root = plaintext;
      }).interface.devices.root.path;
    expectation = "/dev/disk/by-serial/${first_serial}_2";
  }
  {
    name =
      "the initramfs links every disk of the pool by its serial "
      + "as the presence of the place of the pool";
    outcome =
      let
        work = head (head encrypted_pair.interface.realization.early)
          .phases.block_device;
        invocation_record =
          invocation:
          let
            texts = map (argument: argument.text) invocation.arguments;
            tail_index = index: length texts - 3 + index;
          in
          {
            inherit (invocation) program retry;
            shell = genList (index: elemAt texts index) 2;
            arguments = genList (index: elemAt texts (tail_index index)) 3;
          };
      in
      {
        inherit (work) place stage;
        invocations = map invocation_record work.invocations;
      };
    expectation = {
      place = [ "system" ];
      stage = "presence";
      invocations = [
        {
          retry = cymenixos.storage.device_retry;
          program = "/busybox/bin/busybox";
          shell = [
            "sh"
            "-c"
          ];
          arguments = [
            first_serial
            ""
            "/dev/disk/by-serial/${first_serial}"
          ];
        }
        {
          retry = cymenixos.storage.device_retry;
          program = "/busybox/bin/busybox";
          shell = [
            "sh"
            "-c"
          ];
          arguments = [
            second_serial
            ""
            "/dev/disk/by-serial/${second_serial}"
          ];
        }
      ];
    };
  }
  {
    name = "a ciphertext partition reaches the unlocking with the disk of every role";
    outcome = offered_channels encrypted_pair;
    expectation = [
      "unlocking"
      "early"
      "probes"
    ];
  }
  {
    name = "the copies of a ciphertext partition are the links of its disks";
    outcome = (head encrypted_pair.interface.realization.unlocking).places;
    expectation = [
      {
        place = [
          "system"
          "vault"
        ];
        copies = [
          {
            role = "first";
            device.path = "/dev/disk/by-serial/${first_serial}";
          }
          {
            role = "second";
            device.path = "/dev/disk/by-serial/${second_serial}";
          }
        ];
      }
    ];
  }
  {
    name = "a plaintext partition reaches the initramfs alone";
    outcome = offered_channels (outcome {
      partitions.root = plaintext;
    });
    expectation = [
      "early"
      "probes"
    ];
  }
  {
    name = "an entire disk offers the probe that its disks contain no partition table";
    outcome =
      map
        (probe: {
          inherit (probe) name;
          arguments = map (argument: argument.text) probe.invocation.arguments;
        })
        (head (outcome { partitions.root = plaintext; }).interface.realization.probes)
        .probes;
    expectation = [
      {
        name = "partition_table";
        arguments = [ "/dev/disk/by-serial/${first_serial}" ];
      }
    ];
  }
  {
    name = "the table of every disk names the entire disk and no partition";
    outcome = map fromJSON (attrValues encrypted_pair.interface.tables);
    expectation = [
      {
        table = "entire_disk";
        reference = "identifier";
        identifier = first_serial;
        partitions = [ ];
      }
      {
        table = "entire_disk";
        reference = "identifier";
        identifier = second_serial;
        partitions = [ ];
      }
    ];
  }
  {
    name = "a second partition is a type mismatch at the partitions and offers nothing";
    outcome =
      let
        result = outcome {
          partitions = {
            boot = plaintext;
            root = plaintext;
          };
        };
      in
      {
        errors = map cymenixos.error.description result.errors;
        inherit (result.interface) realization;
      };
    expectation = {
      errors = [
        (
          "partitions: expected a single partition, the entire disk, "
          + "found the partitions boot, root"
        )
      ];
      realization = {
        unlocking = [ ];
        early = [ ];
        probes = [ ];
      };
    };
  }
  {
    name = "a size, a position and a preservation are type mismatches at their settings";
    outcome = error_paths (outcome {
      partitions.root = plaintext // {
        position = 2;
        size = "50%";
        preservation.identifier = "6f1e2a7c-3b4d-4e5f-8a9b-0c1d2e3f4a5b";
      };
    });
    expectation = [
      [
        "partitions"
        "root"
        "position"
      ]
      [
        "partitions"
        "root"
        "size"
      ]
      [
        "partitions"
        "root"
        "preservation"
      ]
    ];
  }
  {
    name =
      "a partition or a place of the BIOS boot that the bootloader names on an entire disk is a"
      + " type mismatch, since no table types it";
    outcome =
      map cymenixos.error.description
        (outcome {
          partitions.root = plaintext;
          boot_places = [
            {
              efi_system = {
                pool = "system";
                partition = "root";
              };
              bios_boot = {
                pool = "system";
                partition = null;
              };
            }
          ];
        }).errors;
    expectation = [
      (
        "partitions: expected no place of the bootloader, since a disk without a table types no"
        + " partition, found the partition root the bootloader names"
      )
      (
        "partitions: expected no place of the bootloader, since a disk without a table types no"
        + " partition, found the place of the BIOS boot in the gap of the table"
      )
    ];
  }
  {
    name = "a role of the pool that no disk of the machine states is an error";
    outcome =
      map cymenixos.error.description
        (entire_disk.implementation {
          node.disks = [ "spare" ];
          entries.pool = "system";
          dependencies = {
            disks.entries.first.serial = first_serial;
            partitions.entries.root = plaintext;
            realizations.boot_partitions = [ ];
          };
        }).errors;
    expectation = [
      (
        "disks[0]: collection of port system.hardware.disks.(disk) has no "
        + "entry spare"
      )
    ];
  }
]
