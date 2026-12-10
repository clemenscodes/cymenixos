{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) type;
  subpool = import ../. {
    cymenixos = cymenixos // {
      ports.system.storage = {
        pools = { };
        unlocking = { };
      };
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
in
[
  {
    name = "a change of the adapter of a subpool needs an installation";
    outcome = subpool.adapter_cost.name;
    expectation = "installation";
  }
  {
    name =
      "a subpool depends on its pool, partitions, volumes and the subpool "
      + "that encloses it, never on the unlocking it feeds";
    outcome = attrNames subpool.dependencies;
    expectation = [
      "enclosing"
      "partitions"
      "pool"
      "volumes"
    ];
  }
  {
    name = "a subpool with its name conforms";
    outcome = errors subpool.settings { name = "vault"; };
    expectation = [ ];
  }
  {
    name = "a subpool without its name misses a field";
    outcome = errors subpool.settings { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a name that is a number is a type mismatch";
    outcome = errors subpool.settings { name = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the interface of a subpool maps its volumes to block devices";
    outcome = errors subpool.interface {
      devices.root = {
        path = "/dev/mapper/vault-root";
        step = "subpool vault";
      };
      volume_kind = "block_device";
    };
    expectation = [ ];
  }
  {
    name = "a subpool states whether its volumes are block devices or datasets";
    outcome = errors subpool.interface {
      devices = { };
      volume_kind = "directory";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a device of a subpool without its path misses a field";
    outcome = errors subpool.interface {
      devices.root.step = "subpool vault";
      volume_kind = "block_device";
    };
    expectation = [ "field_absence" ];
  }
]
