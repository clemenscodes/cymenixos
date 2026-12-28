{ cymenixos, ... }:
let
  inherit (cymenixos)
    filling
    type
    ;
  manager = import ../. { inherit cymenixos; };
  inherit (cymenixos.ports.flavors) display;
  automatic_login = {
    account = "alice";
    session = "hyprland";
  };
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = manager.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the manager of a flavor is an option";
    outcome = manager.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the manager needs an activation";
    outcome = manager.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the manager belongs to the machine";
    outcome = map marker_name manager.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the manager needs no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "the manager states no memory by default, so every manager retains its own";
    outcome =
      (filling {
        type = manager.settings;
        value = { };
      }).memory;
    expectation = {
      account = null;
      session = null;
    };
  }
  {
    name = "a memory of the account and the session is a boolean";
    outcome = [
      (errors {
        memory = {
          account = true;
          session = false;
        };
      })
      (errors { memory.account = "presence"; })
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "the manager logs no account in by default";
    outcome =
      (filling {
        type = manager.settings;
        value = { };
      }).automatic_login;
    expectation = null;
  }
  {
    name = "an automatic login logs its account in once by default";
    outcome =
      (filling {
        type = manager.settings;
        value.automatic_login = automatic_login;
      }).automatic_login.repetition;
    expectation = false;
  }
  {
    name = "an automatic login with its account and its session conforms";
    outcome = errors { inherit automatic_login; };
    expectation = [ ];
  }
  {
    name = "a session of an automatic login is the name of a session, never its files";
    outcome = errors {
      automatic_login = automatic_login // {
        session.command = "/usr/bin/Hyprland";
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an automatic login without its session misses a field";
    outcome = errors {
      automatic_login = removeAttrs automatic_login [ "session" ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the manager reads the sessions alone, and its adapters read what each needs";
    outcome =
      manager.dependencies == {
        sessions = type.map (type.adapter display.sessions);
      };
    expectation = true;
  }
  {
    name = "an automatic login without its account misses a field";
    outcome = errors {
      automatic_login = removeAttrs automatic_login [ "account" ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a repetition of the login is a boolean, never a text";
    outcome = errors {
      automatic_login = automatic_login // {
        repetition = "twice";
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting of the port of the manager is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the manager of the display has no entries";
    outcome = manager.entry;
    expectation = null;
  }
]
