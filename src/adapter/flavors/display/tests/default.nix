{ cymenixos, ... }:
let
  inherit (cymenixos)
    filling
    type
    ;
  sessions = import ../sessions { inherit cymenixos; };
  fonts = cymenixos.tree.nodes."flavors/display/fonts".port;
  manager = import ../manager { inherit cymenixos; };
  adapter_arguments = {
    cymenixos = cymenixos // {
      ports = { };
      packages = { };
    };
  };
  xdg_desktop_portal = import ../portals/xdg_desktop_portal adapter_arguments;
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
  portal_preference = filling {
    type = xdg_desktop_portal.settings.fields.preferences.type.element;
    value.backends.defaults = [ "gtk" ];
  };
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
    name = "the family of emoji is Noto Color Emoji by default";
    outcome = font_settings.families.emoji;
    expectation = "Noto Color Emoji";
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
    name = "a preference of the portals names no interface by default";
    outcome = portal_preference.backends;
    expectation = {
      defaults = [ "gtk" ];
      interfaces = { };
    };
  }
]
