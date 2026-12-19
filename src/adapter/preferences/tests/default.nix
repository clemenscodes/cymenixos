{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    filling
    port
    type
    ;
  inherit (cymenixos.authority) account_marker;
  ports = {
    system.users =
      port {
        adapters = cardinality.optional;
        adapter_cost = cost.migration;
      }
      // {
        key = "system.users";
      };
    flavors =
      port {
        adapters = cardinality.optional;
        adapter_cost = cost.reboot;
      }
      // {
        key = "flavors.(flavor)";
      };
  };
  preferences = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  home_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = cymenixos.linux.structures.channels.home;
        inherit value;
      }
    );
  filled_home =
    value:
    filling {
      type = cymenixos.linux.structures.channels.home;
      inherit value;
    };
in
[
  {
    name = "the preferences belong to an account and are an option";
    outcome = {
      markers = map (marker: marker.name) preferences.markers;
      adapters = preferences.adapters.name;
      inherit (preferences) entry;
    };
    expectation = {
      markers = [ "authority.account" ];
      adapters = "multiple";
      entry = "user";
    };
  }
  {
    name = "the accounts of the users admit the entries of the preferences";
    outcome = {
      inherit (preferences.admission.port) key;
      inherit (preferences.admission) setting;
    };
    expectation = {
      key = "system.users";
      setting = "accounts";
    };
  }
  {
    name = "the preferences bind the roles of the flavors";
    outcome = {
      inherit (preferences.binding.port) key;
      inherit (preferences.binding) marker;
    };
    expectation = {
      key = "flavors.(flavor)";
      marker = account_marker;
    };
  }
  {
    name = "a file of a home has its path, its source and the mode 0644";
    outcome =
      (filled_home {
        files = [
          {
            path = ".config/kitty/kitty.conf";
            source = "/kitty.conf";
          }
        ];
      }).files;
    expectation = [
      {
        path = ".config/kitty/kitty.conf";
        source = "/kitty.conf";
        mode = "0644";
      }
    ];
  }
  {
    name = "a directory of a home has the mode 0755";
    outcome =
      (filled_home {
        directories = [ { path = ".local/share/kitty"; } ];
      }).directories;
    expectation = [
      {
        path = ".local/share/kitty";
        mode = "0755";
      }
    ];
  }
  {
    name = "a program of a home is a package and never a text";
    outcome = home_errors { programs = [ "kitty" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "a home has no variable, no file of variables, no service, no step and no persistent "
      + "path by default";
    outcome = {
      inherit (filled_home { }) session activation persistence;
    };
    expectation = {
      session = {
        variables = [ ];
        environment_path = null;
        services = {
          login = [ ];
          graphical_session = [ ];
        };
      };
      activation = [ ];
      persistence = {
        directories = [ ];
        files = [ ];
      };
    };
  }
  {
    name = "a variable of the session of a user states its name and its value";
    outcome = home_errors {
      session.variables = [
        {
          name = "MPD_HOST";
          value = "/run/user/1000/mpd/socket";
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "the activation of a home is a list of invocations";
    outcome = home_errors {
      activation = [
        (cymenixos.process.invocation "/sops" [ "--decrypt" ])
      ];
    };
    expectation = [ ];
  }
  {
    name = "a persistent path of a home is a text";
    outcome = home_errors { persistence.directories = [ 1 ]; };
    expectation = [ "type_mismatch" ];
  }
]
