{ core }:
let
  inherit (core.module_system) filling type;
  sessions = import ../sessions { inherit core; };
  fonts = import ../fonts { inherit core; };
  adapter_arguments = {
    inherit core;
    ports = { };
    packages = { };
  };
  greetd = import ../manager/greetd adapter_arguments;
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
  greetd_errors = type.errors {
    type = greetd.settings;
    value.initial_session.account = "alice";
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
    name = "the initial session of greetd names its account and its command";
    outcome = map (settings_error: settings_error.path) greetd_errors;
    expectation = [
      [
        "initial_session"
        "command"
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
