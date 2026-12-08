{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) filling type;
  filesystem = import ../. {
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
in
[
  {
    name = "a change of the adapter of a file system needs an installation";
    outcome = filesystem.adapter_cost.name;
    expectation = "installation";
  }
  {
    name = "a file system depends on its pool, partitions, unlocking and storage";
    outcome = attrNames filesystem.dependencies;
    expectation = [
      "partitions"
      "pool"
      "storage"
      "unlocking"
    ];
  }
  {
    name = "a file system has no mount point, no options and no owner unless it states them";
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
    name = "a file system with a mount point and options conforms";
    outcome = errors filesystem.settings {
      mount_point = "/";
      options = [ "noatime" ];
    };
    expectation = [ ];
  }
  {
    name = "an option that is a number is a type mismatch";
    outcome = errors filesystem.settings { options = [ 1 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a label is no setting of a file system";
    outcome = errors filesystem.settings { label = "root"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of a file system with subvolumes conforms";
    outcome = errors filesystem.interface {
      format = "btrfs";
      device = "PARTUUID=5f39a1fb";
      mount_point = "/";
      subvolumes.home.mount_point = "/home";
    };
    expectation = [ ];
  }
  {
    name = "an interface without its format misses a field";
    outcome = errors filesystem.interface { device = "PARTUUID=5f39a1fb"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a subvolume without its mount point misses a field";
    outcome = errors filesystem.interface {
      format = "btrfs";
      device = "PARTUUID=5f39a1fb";
      subvolumes.home = { };
    };
    expectation = [ "field_absence" ];
  }
]
