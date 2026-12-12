{ core }:
let
  inherit (core) concern;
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
      accent = "#8aadf4";
      states = {
        error = "#ed8796";
        success = "#a6da95";
      };
    };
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
      palette.accent = "#ffffff";
    };
  };
  empty_exception = role_exception { };
  declined_exception = role_exception {
    theme = {
      presence = "absence";
      palette.accent = "#ffffff";
    };
  };
  affirmed_exception = role_exception {
    theme = {
      presence = "presence";
      palette.accent = "#ffffff";
    };
  };
  monospace_port.key = "flavors.(flavor).appearance.fonts.monospace";
  theme_port.key = "flavors.(flavor).appearance.theme";
  theme_path = [
    "appearance"
    "theme"
  ];
  bound_monospace =
    (concern {
      port = monospace_port;
      interface = monospace;
      exception = stated_exception.fonts.monospace;
      path = [
        "appearance"
        "fonts"
        "monospace"
      ];
    }).value;
  theme_concern =
    interface: exception:
    concern {
      port = theme_port;
      inherit interface exception;
      path = theme_path;
    };
  bound_theme = (theme_concern theme stated_exception.theme).value;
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
    outcome = (theme_concern theme empty_exception.theme).value;
    expectation = theme;
  }
  {
    name = "a color of a state wins beside the stated accent and every other color stays";
    outcome = bound_theme.palette;
    expectation = theme.palette // {
      accent = "#ffffff";
      states = theme.palette.states // {
        error = "#ff0000";
      };
    };
  }
  {
    name = "a color of the palette an exception states wins and the others stay";
    outcome = {
      inherit (bound_theme.palette) accent background;
    };
    expectation = {
      accent = "#ffffff";
      background = "#24273a";
    };
  }
  {
    name = "a concern the role does not receive stays absent";
    outcome = (theme_concern null stated_exception.cursor).value;
    expectation = null;
  }
  {
    name = "an exception of a concern the flavor lacks is a concern absence";
    outcome = map core.error.description (theme_concern null stated_exception.theme)
    .errors;
    expectation = [
      (
        "appearance.theme: exception of concern "
        + "flavors.(flavor).appearance.theme, flavor states no node of it"
      )
    ];
  }
  {
    name = "an exception that states nothing needs no concern";
    outcome = (theme_concern null empty_exception.theme).errors;
    expectation = [ ];
  }
  {
    name = "an exception of a concern the flavor states is no error";
    outcome = (theme_concern theme stated_exception.theme).errors;
    expectation = [ ];
  }
  {
    name = "an exception that states the absence of its concern declines it";
    outcome = (theme_concern theme declined_exception.theme).value;
    expectation = null;
  }
  {
    name = "a declined concern the flavor lacks is no error";
    outcome =
      (theme_concern null (role_exception { theme.presence = "absence"; }).theme)
      .errors;
    expectation = [ ];
  }
  {
    name = "an exception that states the presence lays its values over the concern";
    outcome = (theme_concern theme affirmed_exception.theme).value;
    expectation = theme // {
      palette = theme.palette // {
        accent = "#ffffff";
      };
    };
  }
]
