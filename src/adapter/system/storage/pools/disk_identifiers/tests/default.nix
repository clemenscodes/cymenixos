{ cymenixos, ... }:
let
  inherit (builtins) match;
  disk_identifiers =
    cymenixos.tree.families."system/storage/pools/disk_identifiers";
  disk = {
    serial = "S6B0NL0W000001";
    pool = "system";
  };
  first_identifier = disk_identifiers.partition (disk // { partition = "root"; });
  second_identifier = disk_identifiers.partition {
    serial = "S6B0NL0W000002";
    pool = "system";
    partition = "root";
  };
in
[
  {
    name = "the identifier of a partition is a GUID of version 4 from its serial, pool and name";
    outcome = {
      form =
        match "[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-8[0-9a-f]{3}-[0-9a-f]{12}" first_identifier
        != null;
      distinction = first_identifier != second_identifier;
    };
    expectation = {
      form = true;
      distinction = true;
    };
  }
  {
    name = "the signature of a disk of MBR is eight hexadecimal digits";
    outcome = match "[0-9a-f]{8}" (disk_identifiers.signature disk) != null;
    expectation = true;
  }
  {
    name = "the identifiers of a disk never change, so every machine retains its disks";
    outcome = {
      partition = first_identifier;
      disk = disk_identifiers.disk disk;
      signature = disk_identifiers.signature disk;
    };
    expectation = {
      partition = "59c17172-129d-4f8a-892f-a35feb2d0df3";
      disk = "11190d20-f8aa-423b-89c3-7b6379f35899";
      signature = "92eb7cee";
    };
  }
]
