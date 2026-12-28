{ cymenixos, ... }:
let
  layout = import ../. {
    cymenixos = cymenixos // {
      packages = {
        lib = {
          optional = condition: element: if condition then [ element ] else [ ];
          optionals = condition: elements: if condition then elements else [ ];
          concatMap = function: elements: builtins.concatLists (map function elements);
          concatMapStrings =
            function: elements: builtins.concatStringsSep "" (map function elements);
        };
      };
    };
  };
  data_type = "0fc63daf-8483-4772-8e79-3d69d8477de4";
  partition = position: {
    inherit position;
    size = "1G";
    encryption = false;
    preservation = null;
  };
  stated_partitions = {
    root = partition 2;
    swap = partition 1;
  };
  boot_offer = value: { inherit value; };
  layout_outcome =
    {
      extra_errors ? _: [ ],
      partitions ? stated_partitions,
      boot_locations ? [ ],
      boot_code_gap ? false,
    }:
    layout.outcome
      {
        table = "gpt";
        types = {
          data = data_type;
          efi_system = "system-code";
        };
        inherit boot_code_gap;
        partition_reference = "identifier";
        identifiers = {
          partition = { serial, partition, ... }: "${serial}-${partition}";
          disk = { serial, ... }: serial;
        };
        inherit extra_errors;
      }
      {
        node.disks = [
          "first"
          "second"
        ];
        entries.pool = "system";
        dependencies = {
          disks.entries = {
            first.serial = "one";
            second.serial = "two";
          };
          partitions.entries = partitions;
          realizations.boot_partitions = map boot_offer boot_locations;
        };
      };
  plain = layout_outcome { };
  system_location = {
    pool = "system";
    partition = "swap";
  };
  system_layout = layout_outcome {
    boot_locations = [
      {
        efi_system = system_location;
        bios_boot = null;
      }
    ];
  };
  gap_location = {
    pool = "system";
    partition = null;
  };
  gap_offer = {
    efi_system = null;
    bios_boot = gap_location;
  };
  gap_errors =
    boot_code_gap:
    map cymenixos.error.description
      (layout_outcome {
        boot_locations = [ gap_offer ];
        inherit boot_code_gap;
      }).errors;
in
[
  {
    name = "the layout numbers the partitions by position and names the copy on every disk";
    outcome = map (record: {
      inherit (record)
        name
        index
        identifiers
        identifier
        ;
    }) plain.interface.partitions;
    expectation = [
      {
        name = "swap";
        index = 1;
        identifiers = {
          first = "one-swap";
          second = "two-swap";
        };
        identifier = "one-swap";
      }
      {
        name = "root";
        index = 2;
        identifiers = {
          first = "one-root";
          second = "two-root";
        };
        identifier = "one-root";
      }
    ];
  }
  {
    name = "the layout states the table of every disk with its own identifiers";
    outcome = builtins.mapAttrs (
      _: text:
      map (partition: partition.identifier) (builtins.fromJSON text).partitions
    ) plain.interface.tables;
    expectation = {
      first = [
        "one-swap"
        "one-root"
      ];
      second = [
        "two-swap"
        "two-root"
      ];
    };
  }
  {
    name =
      "the table of every disk states the type of data for every partition no bootloader"
      + " names, and the layout adds no partition of its own";
    outcome = map (partition: {
      inherit (partition) name type;
    }) (builtins.fromJSON plain.interface.tables.first).partitions;
    expectation = [
      {
        name = "swap";
        type = data_type;
      }
      {
        name = "root";
        type = data_type;
      }
    ];
  }
  {
    name = "the partition the bootloader names as its EFI system partition takes that type";
    outcome = map (partition: {
      inherit (partition) name type;
    }) (builtins.fromJSON system_layout.interface.tables.first).partitions;
    expectation = [
      {
        name = "swap";
        type = "system-code";
      }
      {
        name = "root";
        type = data_type;
      }
    ];
  }
  {
    name =
      "a location of the BIOS boot without a partition is an error on a table without a gap for"
      + " the boot code, and none on a table with one";
    outcome = {
      gapless = gap_errors false;
      gap = gap_errors true;
    };
    expectation = {
      gapless = [
        (
          "partitions: expected a BIOS boot partition the bootloader names, since the table gpt"
          + " retains no boot code in its gap, found no partition"
        )
      ];
      gap = [ ];
    };
  }
  {
    name = "a partition the bootloader names for a type its table does not record is an error";
    outcome =
      map cymenixos.error.description
        (layout_outcome {
          boot_locations = [
            {
              efi_system = null;
              bios_boot = {
                pool = "system";
                partition = "root";
              };
            }
          ];
        }).errors;
    expectation = [
      (
        "partitions.root: expected a partition of a type the table gpt records, data or"
        + " efi_system, found the bios_boot partition the bootloader names"
      )
    ];
  }
  {
    name = "the layout adds the extra errors of its adapter";
    outcome = (layout_outcome { extra_errors = node: [ node.disks ]; }).errors;
    expectation = [
      [
        "first"
        "second"
      ]
    ];
  }
]
