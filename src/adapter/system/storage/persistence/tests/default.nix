{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) filling type;
  persistence = import ../. {
    cymenixos = cymenixos // {
      inherit (cymenixos.tree) ports;
    };
  };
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
    name =
      "the persistence depends on the file systems of partitions and volumes"
      + " and on the homes of the users";
    outcome = attrNames persistence.dependencies;
    expectation = [
      "partition_file_systems"
      "preferences"
      "volume_file_systems"
    ];
  }
  {
    name = "the persistence reads the homes of every user in every flavor";
    outcome = {
      inherit (persistence.dependencies.preferences) variant;
      port = persistence.dependencies.preferences.port.key;
    };
    expectation = {
      variant = "reception";
      port = "preferences.(user)";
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
    name = "a directory is kept with the mode 0755 and no owner unless it states them";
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
    name = "a file is kept with the mode 0755 for its directory unless stated";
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
        directory_mode = "0755";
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
          directory_mode = "0755";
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
