{ core }:
let
  inherit (core.concern) binding;
  inherit (core.module_system) filling;
  inherit (core.appearance.structures) exception;
  monospace = {
    family = "Iosevka Nerd Font Mono";
    size = 12;
    package = "/fonts/iosevka";
  };
  theme = {
    name = "Catppuccin Macchiato";
    mode = "dark_mode";
    palette = {
      background = "#24273a";
      states = {
        error = "#ed8796";
        success = "#a6da95";
      };
    };
    files = {
      kitty = "/themes/macchiato.conf";
      bat = "/themes/macchiato.tmTheme";
    };
    extensions.chromium = "cmpdlhmnmjhihmcfnigoememnffkimlk";
    names.zed = "Catppuccin Macchiato";
  };
  role_exception =
    value:
    filling {
      type = exception;
      inherit value;
    };
  stated_exception = role_exception {
    fonts.monospace.size = 14;
    theme = {
      palette.states.error = "#ff0000";
      files.kitty = "/themes/night.conf";
    };
  };
  empty_exception = role_exception { };
  bound_monospace = binding {
    interface = monospace;
    exception = stated_exception.fonts.monospace;
  };
  bound_theme = binding {
    interface = theme;
    exception = stated_exception.theme;
  };
in
[
  {
    name = "the size an exception states wins and the family stays";
    outcome = bound_monospace;
    expectation = monospace // {
      size = 14;
    };
  }
  {
    name = "an exception that states nothing keeps the interface whole";
    outcome = binding {
      interface = theme;
      exception = empty_exception.theme;
    };
    expectation = theme;
  }
  {
    name = "a color of a state wins and every other color stays";
    outcome = bound_theme.palette;
    expectation = theme.palette // {
      states = theme.palette.states // {
        error = "#ff0000";
      };
    };
  }
  {
    name = "a file of an exception replaces its format and keeps the others";
    outcome = bound_theme.files;
    expectation = {
      kitty = "/themes/night.conf";
      bat = "/themes/macchiato.tmTheme";
    };
  }
  {
    name = "a concern the role does not receive stays absent";
    outcome = binding {
      interface = null;
      exception = stated_exception.cursor;
    };
    expectation = null;
  }
  {
    name = "an exception of a concern the flavor lacks is a concern absence";
    outcome = map core.error.description (
      core.concern.errors {
        interface = null;
        exception = stated_exception.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = "flavors.(flavor).appearance.theme";
      }
    );
    expectation = [
      (
        "appearance.theme: the role states an exception of the concern "
        + "flavors.(flavor).appearance.theme, and the flavor states no node of it"
      )
    ];
  }
  {
    name = "an exception that states nothing needs no concern";
    outcome = core.concern.errors {
      interface = null;
      exception = empty_exception.theme;
      path = [ ];
      key = "flavors.(flavor).appearance.theme";
    };
    expectation = [ ];
  }
  {
    name = "an exception of a concern the flavor states is no error";
    outcome = core.concern.errors {
      interface = theme;
      exception = stated_exception.theme;
      path = [ ];
      key = "flavors.(flavor).appearance.theme";
    };
    expectation = [ ];
  }
]
