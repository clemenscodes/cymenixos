{ cymenixos, ... }:
let
  inherit (builtins) attrNames removeAttrs;
  inherit (cymenixos) filling type;
  pools = import ../. {
    cymenixos = cymenixos // {
      ports = { };
    };
  };
  errors =
    type_value: value:
    map (entry: entry.variant) (
      type.errors {
        type = type_value;
        inherit value;
      }
    );
  partition = {
    name = "root";
    identifier = "5f39a1fb-7219-4124-8f2e-f5ee1ed3e2ca";
    position = 1;
  };
  device = {
    path = "PARTUUID=5f39a1fb-7219-4124-8f2e-f5ee1ed3e2ca";
  };
  interface = {
    disks = [ "system" ];
    table = "gpt";
    partitions = [ partition ];
    devices.root = device;
  };
in
[
  {
    name = "a pool is an entry named pool, and a change of its adapter migrates";
    outcome = {
      inherit (pools) entry;
      cost = pools.adapter_cost.name;
    };
    expectation = {
      entry = "pool";
      cost = "migration";
    };
  }
  {
    name =
      "a pool depends on the disks of the machine and its partitions, and no firmware adds a"
      + " partition";
    outcome = attrNames pools.dependencies;
    expectation = [
      "disks"
      "partitions"
    ];
  }
  {
    name = "a pool names no disk unless it states them";
    outcome = filling {
      type = pools.settings;
      value = { };
    };
    expectation.disks = [ ];
  }
  {
    name = "a pool with a list of disks conforms";
    outcome = errors pools.settings {
      disks = [
        "system"
        "data"
      ];
    };
    expectation = [ ];
  }
  {
    name = "a disk that is no list of texts is a type mismatch";
    outcome = errors pools.settings { disks = "system"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting beside the disks of a pool is unknown";
    outcome = errors pools.settings { size = "1T"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "an interface with its disks, table, partitions and devices conforms";
    outcome = errors pools.interface interface;
    expectation = [ ];
  }
  {
    name = "an interface without its devices misses a field";
    outcome = errors pools.interface (removeAttrs interface [ "devices" ]);
    expectation = [ "field_absence" ];
  }
  {
    name = "a partition record whose position is a text is a type mismatch";
    outcome = errors pools.interface (
      interface
      // {
        partitions = [ (partition // { position = "first"; }) ];
      }
    );
    expectation = [ "type_mismatch" ];
  }
]
