{ cymenixos, ... }:
let
  inherit (cymenixos)
    filling
    type
    ;
  manager = import ../. { inherit cymenixos; };
  inherit (cymenixos.ports.flavors) appearance display;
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
    outcome = manager.presence.name;
    expectation = "option";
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
    name = "the manager states no memory by default, so every manager keeps its own";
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
    name = "a memory of the account and the session is a presence or an absence";
    outcome = [
      (errors {
        memory = {
          account = "presence";
          session = "absence";
        };
      })
      (errors { memory.account = true; })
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
    expectation = "single_login";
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
        session = {
          desktop_entry = "hyprland.desktop";
          command = "/usr/bin/Hyprland";
        };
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
    name = "the manager reads the sessions, the appearance and the region";
    outcome =
      manager.dependencies == {
        sessions = type.map (type.adapter display.sessions);
        theme = type.map (type.adapter appearance.theme);
        cursor = type.map (type.adapter appearance.cursor);
        fonts.text = type.map (type.adapter appearance.fonts.text);
        region = type.map (type.adapter cymenixos.ports.flavors.region);
      };
    expectation = true;
  }
  {
    name = "the manager states no exception of the region by default";
    outcome =
      (filling {
        type = manager.settings;
        value = { };
      }).region.presence;
    expectation = null;
  }
  {
    name = "the manager states no exception of the appearance by default";
    outcome =
      (filling {
        type = manager.settings;
        value = { };
      }).appearance.theme.presence;
    expectation = null;
  }
  {
    name = "the manager states no exception of the input by default";
    outcome =
      (filling {
        type = manager.settings;
        value = { };
      }).input.keyboard.presence;
    expectation = null;
  }
  {
    name = "an exception of the input states the model and the options of the keyboard";
    outcome = errors {
      input.keyboard = {
        model = "pc104";
        options = [ "terminate:ctrl_alt_bksp" ];
      };
    };
    expectation = [ ];
  }
  {
    name = "an automatic login without its account misses a field";
    outcome = errors {
      automatic_login = removeAttrs automatic_login [ "account" ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a repetition of the login that is unknown is a mismatch";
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
