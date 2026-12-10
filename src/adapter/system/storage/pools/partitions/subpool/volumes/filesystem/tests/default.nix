{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) filling type;
  filesystem = import ../. {
    cymenixos = cymenixos // {
      ports.system.storage.pools.partitions.subpool = { };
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
    name = "a change of the adapter of the file system of a volume installs";
    outcome = filesystem.adapter_cost.name;
    expectation = "installation";
  }
  {
    name =
      "the file system of a volume depends on its subpool, its volumes, "
      + "the unlocking and the storage";
    outcome = attrNames filesystem.dependencies;
    expectation = [
      "storage"
      "subpool"
      "unlocking"
      "volumes"
    ];
  }
  {
    name = "the file system of a volume has no mount point and no owner unless it states them";
    outcome = filling {
      type = filesystem.settings;
      value = { };
    };
    expectation = {
      mount_point = null;
      options = [ ];
      owner = null;
    };
  }
  {
    name = "a mount point that is a list is a type mismatch";
    outcome = errors filesystem.settings { mount_point = [ "/home" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a label is no setting of the file system of a volume";
    outcome = errors filesystem.settings { label = "home"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "an interface with its format and device conforms";
    outcome = errors filesystem.interface {
      format = "ext4";
      device = "/dev/mapper/vault-root";
    };
    expectation = [ ];
  }
  {
    name = "an interface without its device misses a field";
    outcome = errors filesystem.interface { format = "ext4"; };
    expectation = [ "field_absence" ];
  }
]
