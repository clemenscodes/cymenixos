{ cymenixos, ... }:
let
  inherit (cymenixos)
    dependency
    filling
    table
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop) panel;
  marker_name = marker: marker.name;
  location_name = location: location.name;
  option_key = location: {
    inherit (location.type) variant;
    inherit (location.type.element.port) key;
  };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = panel.settings;
        inherit value;
      }
    );
  interface_errors =
    value:
    map (interface_error: interface_error.variant) (
      type.errors {
        type = panel.interface;
        inherit value;
      }
    );
  neutral_settings = filling {
    type = panel.settings;
    value = { };
  };
in
[
  {
    name = "a flavor may leave out the panels";
    outcome = panel.adapters.name;
    expectation = "list";
  }
  {
    name = "a change of the adapter of a panel needs an activation";
    outcome = panel.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a panel is a role of an account";
    outcome = map marker_name panel.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor selects its panels side by side as a list of adapters";
    outcome = {
      cardinality = panel.adapters.name;
      inherit (panel) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a panel needs no setting of the port";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a setting of the port of a panel is unknown";
    outcome = errors { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a panel takes an exception of the appearance";
    outcome = errors { appearance.fonts.monospace.size = 14; };
    expectation = [ ];
  }
  {
    name =
      "every panel reads its appearance, the region, the sound, the night light, the backlight,"
      + " the battery,"
      + " the clients and the synchronizations of the mail, the center of the notifications and"
      + " the roles it starts";
    outcome = table location_name option_key (
      dependency.locations panel.dependencies
    );
    expectation = {
      backlight = {
        variant = "option";
        key = "flavors.(flavor).display.backlight";
      };
      audio = {
        variant = "option";
        key = "flavors.(flavor).session.audio";
      };
      battery = {
        variant = "option";
        key = "flavors.(flavor).hardware.battery";
      };
      cursor = {
        variant = "option";
        key = "flavors.(flavor).appearance.cursor";
      };
      "fonts.monospace" = {
        variant = "option";
        key = "flavors.(flavor).appearance.fonts.monospace";
      };
      "fonts.symbols" = {
        variant = "option";
        key = "flavors.(flavor).appearance.fonts.symbols";
      };
      "fonts.text" = {
        variant = "option";
        key = "flavors.(flavor).appearance.fonts.text";
      };
      icons = {
        variant = "option";
        key = "flavors.(flavor).appearance.icons";
      };
      login = {
        variant = "option";
        key = "flavors.(flavor).session.login";
      };
      night_light = {
        variant = "option";
        key = "flavors.(flavor).session.desktop.night_light";
      };
      notifications = {
        variant = "option";
        key = "flavors.(flavor).session.desktop.notifications";
      };
      "mail.clients" = {
        variant = "map";
        key = "flavors.(flavor).applications.mail.clients";
      };
      "mail.synchronization" = {
        variant = "map";
        key = "flavors.(flavor).applications.mail.synchronization";
      };
      region = {
        variant = "option";
        key = "flavors.(flavor).region";
      };
      theme = {
        variant = "option";
        key = "flavors.(flavor).appearance.theme";
      };
    };
  }
  {
    name = "a panel binds no chord the account did not declare";
    outcome = {
      panel = neutral_settings.chords;
      night_light = neutral_settings.night_light.chords;
    };
    expectation = {
      panel = {
        launcher = null;
        power_menu = null;
        notification_center = null;
        emoji_picker = null;
      };
      night_light = {
        brightness = {
          increment = null;
          decrement = null;
        };
        temperature = {
          increment = null;
          decrement = null;
        };
        warmth = null;
        display = null;
        reset = null;
      };
    };
  }
  {
    name = "the range of the night light is a setting of the night light, never of a panel";
    outcome = errors { night_light.temperature.warmth = 3400; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a panel names no hardware, no program and no format by default";
    outcome = {
      inherit (neutral_settings)
        power_menu
        battery
        temperature
        power_supply
        clock
        mail
        audio
        graphics_load
        taskbar
        ;
    };
    expectation = {
      power_menu.lock = null;
      battery = {
        levels = {
          warning = null;
          danger = null;
        };
      };
      temperature = {
        sensor = null;
        danger = null;
      };
      power_supply.sensor = null;
      clock = {
        time = null;
        date = null;
      };
      mail.client = null;
      audio.mixer = null;
      graphics_load.monitor = null;
      taskbar.exclusions = [ ];
    };
  }
  {
    name = "a chord of a panel is a desktop chord";
    outcome = errors {
      chords.launcher = {
        modifiers = [ "SUPER" ];
        key = "D";
      };
    };
    expectation = [ ];
  }
  {
    name = "a chord of a panel is never a text";
    outcome = errors { night_light.chords.reset = "SUPER+ALT+BACKSPACE"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a panel that serves the notifications states the program that sends them";
    outcome = interface_errors {
      notifications.sender = "/bin/notify-send";
      tray = true;
    };
    expectation = [ ];
  }
  {
    name = "a panel that serves no notifications states no notification service";
    outcome = interface_errors {
      notifications = null;
      tray = false;
    };
    expectation = [ ];
  }
  {
    name = "a panel states whether it hosts the tray";
    outcome = interface_errors { notifications = null; };
    expectation = [ "field_absence" ];
  }
]
