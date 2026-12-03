{ cymenixos, ... }:
let
  partitions_key = "system.storage.pools.(pool).partitions.(partition)";
  ports.system.storage = {
    key = "system.storage";
    pools = {
      key = "system.storage.pools.(pool)";
      partitions = {
        key = partitions_key;
        subpool.volumes.key = "${partitions_key}.subpool.volumes.(volume)";
      };
    };
  };
  linux = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  outcome =
    root:
    linux.implementation {
      node.root = {
        pool = "system";
        volume = null;
      }
      // root;
      dependencies = {
        pools.system.partitions = [ { name = "root"; } ];
        subpools = { };
      };
    };
in
[
  {
    name = "a linux belongs to the storage";
    outcome = {
      port = linux.port.key;
      inherit (linux) name;
    };
    expectation = {
      port = "system.storage";
      name = "linux";
    };
  }
  {
    name = "the interface of the storage states the root of its node";
    outcome = outcome { partition = "root"; };
    expectation = {
      interface.root = {
        pool = "system";
        partition = "root";
        volume = null;
      };
      errors = [ ];
    };
  }
  {
    name = "a root that names a partition its pool lacks is an error";
    outcome =
      map cymenixos.error.description
        (outcome { partition = "boot"; }).errors;
    expectation = [
      (
        "root.partition: collection of port "
        + "system.storage.pools.(pool).partitions.(partition) has no entry "
        + "boot"
      )
    ];
  }
]
