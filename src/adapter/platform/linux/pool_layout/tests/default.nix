{ cymenixos, ... }:
let
  inherit (cymenixos.linux) pool_layout;
  ports = {
    system.storage.unlocking.key = "system.storage.unlocking";
    flavors = {
      startup.initramfs.key = "flavors.(flavor).startup.initramfs";
      base.hierarchy.key = "flavors.(flavor).base.hierarchy";
    };
  };
  layout = pool_layout {
    cymenixos = cymenixos // {
      inherit ports;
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
  partition = position: {
    inherit position;
    size = "1G";
    encryption = "plaintext";
    preservation = null;
  };
  outcome =
    extra_errors:
    layout.outcome
      {
        table = "gpt";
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
          partitions.entries = {
            root = partition 2;
            swap = partition 1;
          };
          firmware = null;
        };
      };
  plain = outcome (_: [ ]);
in
[
  {
    name = "the layout numbers the partitions by position and names the copy on every disk";
    outcome = map (record: {
      inherit (record)
        name
        number
        identifiers
        identifier
        ;
    }) plain.interface.partitions;
    expectation = [
      {
        name = "swap";
        number = 1;
        identifiers = {
          first = "one-swap";
          second = "two-swap";
        };
        identifier = "one-swap";
      }
      {
        name = "root";
        number = 2;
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
    name = "the layout adds the extra errors of its adapter";
    outcome = (outcome (node: [ node.disks ])).errors;
    expectation = [
      [
        "first"
        "second"
      ]
    ];
  }
]
