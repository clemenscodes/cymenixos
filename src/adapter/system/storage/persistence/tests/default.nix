{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) filling type;
  tree_cymenixos = cymenixos // {
    inherit (cymenixos.tree) ports;
  };
  persistence = import ../. { cymenixos = tree_cymenixos; };
  bind_mount = import ../bind_mount { cymenixos = tree_cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = persistence.settings;
        inherit value;
      }
    );
  location = {
    pool = "system";
    partition = "data";
  };
in
[
  {
    name = "a change of the adapter of the persistence needs a reboot";
    outcome = persistence.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the persistence depends on the file systems of partitions and volumes";
    outcome = attrNames persistence.dependencies;
    expectation = [
      "partition_file_systems"
      "volume_file_systems"
    ];
  }
  {
    name = "the bind mounts of the persistence read the homes of every user in every flavor";
    outcome = {
      inherit (bind_mount.dependencies.realizations.home) variant channel;
    };
    expectation = {
      variant = "realizations";
      channel = "home";
    };
  }
  {
    name = "the location of a persistence names no volume and no subvolume";
    outcome =
      (filling {
        type = persistence.settings;
        value = { inherit location; };
      }).location;
    expectation = {
      inherit (location) pool partition;
      volume = null;
      subvolume = null;
    };
  }
  {
    name = "a directory is retained with the mode 0755 and no owner unless it states them";
    outcome =
      (filling {
        type = persistence.settings;
        value = {
          inherit location;
          directories = [ { path = "/var/lib"; } ];
        };
      }).directories;
    expectation = [
      {
        path = "/var/lib";
        mode = "0755";
        owner = null;
      }
    ];
  }
  {
    name = "a file is retained with the mode 0755 for its directory unless stated";
    outcome =
      (filling {
        type = persistence.settings;
        value = {
          inherit location;
          files = [ { path = "/etc/machine-id"; } ];
        };
      }).files;
    expectation = [
      {
        path = "/etc/machine-id";
        directory.mode = "0755";
      }
    ];
  }
  {
    name = "a persistence with a location, directories and files conforms";
    outcome = errors {
      location = location // {
        volume = "home";
        subvolume = "persist";
      };
      directories = [
        {
          path = "/var/lib";
          mode = "0700";
        }
      ];
      files = [
        {
          path = "/etc/machine-id";
          directory.mode = "0755";
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "a persistence without its location misses a field";
    outcome = errors { directories = [ { path = "/var/lib"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a location without its partition misses a field";
    outcome = errors { location.pool = "system"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a directory without its path misses a field";
    outcome = errors {
      inherit location;
      directories = [ { mode = "0700"; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a file that is a plain text is a type mismatch";
    outcome = errors {
      inherit location;
      files = [ "/etc/machine-id" ];
    };
    expectation = [ "type_mismatch" ];
  }
]
