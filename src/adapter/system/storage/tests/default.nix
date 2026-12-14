{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) filling type;
  subpool_key = "system.storage.pools.(pool).partitions.(partition).subpool";
  storage = import ../. {
    cymenixos = cymenixos // {
      ports.system.storage.pools = {
        key = "system.storage.pools.(pool)";
        partitions.subpool.key = subpool_key;
      };
    };
  };
  structure_errors =
    structure: value:
    map (entry: entry.variant) (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  errors = structure_errors storage.settings;
in
[
  {
    name = "the storage is an option of the machine whose adapter installs it";
    outcome = {
      adapters = storage.adapters.name;
      cost = storage.adapter_cost.name;
      markers = map (marker: marker.name) storage.markers;
    };
    expectation = {
      adapters = "optional";
      cost = "installation";
      markers = [ cymenixos.authority.machine_marker.name ];
    };
  }
  {
    name = "the storage depends on its pools, their subpools and the unlocking";
    outcome = attrNames storage.dependencies;
    expectation = [
      "pools"
      "subpools"
      "unlocking"
    ];
  }
  {
    name = "the storage states its root by its pool and its partition";
    outcome = filling {
      type = storage.settings;
      value.root = {
        pool = "system";
        partition = "root";
      };
    };
    expectation.root = {
      pool = "system";
      partition = "root";
      volume = null;
    };
  }
  {
    name = "a storage without its root misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a root found by a mount point is no setting of the storage";
    outcome = errors {
      root = {
        pool = "system";
        partition = "root";
        mount_point = "/";
      };
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a change of the root needs an installation";
    outcome = storage.settings.fields.root.cost.name;
    expectation = "installation";
  }
  {
    name = "the interface of the storage states its root";
    outcome = structure_errors storage.interface {
      root = {
        pool = "system";
        partition = "vault";
        volume = "root";
      };
    };
    expectation = [ ];
  }
]
