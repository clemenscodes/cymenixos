{ cymenixos, ... }:
let
  inherit (builtins) genList listToAttrs;
  disk_identifiers =
    cymenixos.tree.families."system/storage/pools/disk_identifiers";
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
      index:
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
      ] index;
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
  signature = disk_identifiers.signature {
    inherit serial;
    pool = "system";
  };
  partition = position: {
    name = "part${toString position}";
    value = {
      inherit position;
      size = "1G";
      encryption = false;
      preservation = null;
    };
  };
  boot_offer = value: { inherit value; };
  outcome =
    {
      partitions,
      boot_locations ? [ ],
    }:
    mbr.implementation {
      node.disks = [ "system" ];
      entries.pool = "system";
      dependencies = {
        disks.entries.system.serial = serial;
        partitions.entries = partitions;
        realizations.boot_partitions = map boot_offer boot_locations;
      };
    };
  six_partitions = listToAttrs (genList (index: partition (index + 1)) 6);
  six_records = (outcome { partitions = six_partitions; }).interface.partitions;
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
    outcome = map (record: record.index) six_records;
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
    name =
      "a mbr writes the type byte of the partition the bootloader names and of data for every"
      + " other, and adds no partition";
    outcome =
      map (record: { inherit (record) name type; })
        (builtins.fromJSON
          (outcome {
            partitions = listToAttrs [ (partition 1) ] // {
              efi = {
                position = 0;
                size = "300M";
                encryption = false;
                preservation = null;
              };
            };
            boot_locations = [
              {
                efi_system = {
                  pool = "system";
                  partition = "efi";
                };
                bios_boot = null;
              }
            ];
          }).interface.tables.system
        ).partitions;
    expectation = [
      {
        name = "efi";
        type = "ef";
      }
      {
        name = "part1";
        type = "83";
      }
    ];
  }
  {
    name =
      "a mbr retains the code of a bootloader for the BIOS in its gap and finds its partitions by"
      + " identifier";
    outcome =
      let
        result = outcome {
          partitions = listToAttrs [ (partition 1) ];
          boot_locations = [
            {
              efi_system = null;
              bios_boot = {
                pool = "system";
                partition = null;
              };
            }
          ];
        };
      in
      {
        inherit (result) errors;
        path = result.interface.devices.part1.path;
      };
    expectation = {
      errors = [ ];
      path = "PARTUUID=${signature}-01";
    };
  }
  {
    name = "a BIOS boot partition the bootloader names on a mbr is a type mismatch";
    outcome =
      map (entry: entry.variant)
        (outcome {
          partitions = listToAttrs [ (partition 1) ];
          boot_locations = [
            {
              efi_system = null;
              bios_boot = {
                pool = "system";
                partition = "part1";
              };
            }
          ];
        }).errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a foreign partition on a mbr is a type mismatch";
    outcome =
      map (entry: entry.variant)
        (outcome {
          partitions.windows = {
            position = 1;
            size = "100%";
            encryption = false;
            preservation.identifier = "${signature}-01";
          };
        }).errors;
    expectation = [ "type_mismatch" ];
  }
]
