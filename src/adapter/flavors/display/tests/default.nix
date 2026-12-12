{ cymenixos, ... }:
let
  inherit (builtins) head;
  inherit (cymenixos)
    filling
    type
    ;
  sessions = import ../sessions { inherit cymenixos; };
  fonts = cymenixos.tree.nodes."flavors/display/fonts".port;
  manager = import ../manager { inherit cymenixos; };
  portals = import ../portals { inherit cymenixos; };
  font_settings = filling {
    type = fonts.settings;
    value = {
      families = {
        monospace = "Lilex Nerd Font";
        sans_serif = "Lilex Nerd Font";
        serif = "Lilex Nerd Font";
      };
      replacement.family = "Lilex Nerd Font";
    };
  };
  portal_reception = filling {
    type = portals.reception.structure;
    value.backends = [
      {
        package = {
          type = "derivation";
          outPath = "/portal-gtk";
        };
        name = "gtk";
      }
    ];
  };
  portal_backend = head portal_reception.backends;
  manager_errors = type.errors {
    type = manager.settings;
    value.automatic_login.account = "alice";
  };
in
[
  {
    name = "every session of the display manager is an entry";
    outcome = sessions.entry;
    expectation = "session";
  }
  {
    name = "the fonts prefer no family of emoji by default";
    outcome = font_settings.families.emoji;
    expectation = null;
  }
  {
    name = "a replacement of fonts replaces no family by default";
    outcome = font_settings.replacement.families;
    expectation = [ ];
  }
  {
    name = "the automatic login of the manager names its account and its session";
    outcome = map (settings_error: settings_error.path) manager_errors;
    expectation = [
      [
        "automatic_login"
        "session"
      ]
    ];
  }
  {
    name = "a backend of the portals names no desktop and no interface by default";
    outcome = {
      inherit (portal_backend) desktop interfaces;
    };
    expectation = {
      desktop = null;
      interfaces = [ ];
    };
  }
]
