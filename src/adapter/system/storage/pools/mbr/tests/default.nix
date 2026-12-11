{ cymenixos, ... }:
let
  inherit (builtins) genList listToAttrs;
  inherit (cymenixos.storage) identifiers;
  ports = {
    system = {
      hardware.disks.key = "system.hardware.disks.(disk)";
      startup.bootloader.key = "system.startup.bootloader";
      storage = {
        pools = {
          key = "system.storage.pools.(pool)";
          dependencies = { };
        };
        unlocking.key = "system.storage.unlocking";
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
    toHexString =
      number:
      builtins.elemAt [
        "0"
        "1"
        "2"
        "3"
        "4"
        "5"
        "6"
        "7"
        "8"
        "9"
        "A"
      ] number;
    toLower = builtins.replaceStrings [ "A" ] [ "a" ];
    toUpper = _: "EFI_SYSTEM";
  };
  mbr = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit lib;
        coreutils = "/coreutils";
        dosfstools = "/dosfstools";
        mtools = "/mtools";
        util-linux = "/util-linux";
        writeShellApplication = program: "/${program.name}\n${program.text}";
        writeText = name: _: "/${name}";
      };
    };
  };
  serial = "S6B0NL0W000001";
  signature = identifiers.signature {
    inherit serial;
    pool = "system";
  };
  partition = position: {
    name = "part${toString position}";
    value = {
      inherit position;
      size = "1G";
      encryption = "plaintext";
      preservation = null;
      type = "83";
    };
  };
  outcome =
    { partitions }:
    mbr.implementation {
      node.disks = [ "system" ];
      entries.pool = "system";
      dependencies = {
        disks.entries.system.serial = serial;
        partitions.entries = partitions;
      };
    };
  six_partitions = listToAttrs (genList (index: partition (index + 1)) 6);
  six_records = (outcome { partitions = six_partitions; }).interface.partitions;
  record_number = record: {
    inherit (record) name number;
  };
in
[
  {
    name = "a mbr belongs to the pools";
    outcome = {
      port = mbr.port.key;
      inherit (mbr) name;
    };
    expectation = {
      port = "system.storage.pools.(pool)";
      name = "mbr";
    };
  }
  {
    name = "from the fifth partition on the partitions are logical and numbered from 5";
    outcome = map (record: record.number) six_records;
    expectation = [
      1
      2
      3
      5
      6
      7
    ];
  }
  {
    name = "the identifier of a partition is the signature of its disk and its number";
    outcome =
      map (record: record.identifier)
        (outcome {
          partitions = listToAttrs [ (partition 1) ];
        }).interface.partitions;
    expectation = [ "${signature}-01" ];
  }
  {
    name = "a mbr states the type byte every partition declares and adds no partition";
    outcome =
      map (record: record_number record // { inherit (record) type; })
        (outcome {
          partitions = listToAttrs [ (partition 1) ] // {
            efi = {
              position = 0;
              size = "300M";
              encryption = "plaintext";
              preservation = null;
              type = "ef";
            };
          };
        }).interface.partitions;
    expectation = [
      {
        name = "efi";
        number = 1;
        type = "ef";
      }
      {
        name = "part1";
        number = 2;
        type = "83";
      }
    ];
  }
  {
    name = "a mbr states its table and finds its partitions by identifier";
    outcome =
      let
        result = outcome { partitions = listToAttrs [ (partition 1) ]; };
      in
      {
        inherit (result.interface) table;
        path = result.interface.devices.part1.path;
      };
    expectation = {
      table = "mbr";
      path = "PARTUUID=${signature}-01";
    };
  }
  {
    name = "a foreign partition on a mbr is a type mismatch";
    outcome =
      map (entry: entry.variant)
        (outcome {
          partitions.windows = {
            position = 1;
            size = "100%";
            encryption = "plaintext";
            type = "83";
            preservation.identifier = "${signature}-01";
          };
        }).errors;
    expectation = [ "type_mismatch" ];
  }
]
