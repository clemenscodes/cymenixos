{ core }:
let
  inherit (builtins) concatStringsSep removeAttrs;
  inherit (core.appearance) structures;
  inherit (core.module_system) filling type;
  error_variant = stated_error: stated_error.variant;
  palette_template = concatStringsSep " " [
    "@background@"
    "@foreground@"
    "@accent@"
    "@selection@"
    "@border@"
    "@shadow@"
    "@subtext@"
    "@hint@"
    "@highlight@"
    "@error@"
    "@success@"
    "@warning@"
  ];
  palette_colors = concatStringsSep " " [
    "#000000"
    "#111111"
    "#222222"
    "#333333"
    "#444444"
    "#555555"
    "#666666"
    "#6a6a6a"
    "#777777"
    "#888888"
    "#999999"
    "#aaaaaa"
  ];
  errors =
    structure: value:
    map error_variant (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  exception_errors = errors structures.exception;
  states = {
    error = "#ff0000";
    success = "#00ff00";
    warning = "#ffff00";
  };
  terminal_colors = {
    black = "#000000";
    red = "#110000";
    green = "#001100";
    yellow = "#111100";
    blue = "#000011";
    magenta = "#110011";
    cyan = "#001111";
    white = "#111111";
  };
  terminal = {
    regular_colors = terminal_colors;
    bright_colors = terminal_colors // {
      white = "#ffffff";
    };
    borders = {
      focus = "#aa0000";
      rest = "#00aa00";
    };
    tabs = {
      focus = "#0000aa";
      rest = "#aaaa00";
    };
    marks = [
      "#bb0000"
      "#00bb00"
    ];
  };
  palette = {
    background = "#000000";
    foreground = "#ffffff";
    accent = "#ff0000";
    selection = "#111111";
    surface = "#121212";
    border = "#222222";
    shadow = "#333333";
    subtext = "#444444";
    hint = "#4a4a4a";
    highlight = "#555555";
    overlay = "#00000080";
    inherit states terminal;
  };
  terminal_template = concatStringsSep " " [
    "@regular_black@"
    "@regular_white@"
    "@bright_white@"
    "@border_focus@"
    "@border_rest@"
    "@tab_focus@"
    "@tab_rest@"
  ];
  font_package = derivation {
    name = "font";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  font_exception = {
    family = null;
    size = null;
  };
  font_features = {
    ligatures = true;
    icons = false;
  };
  empty_exception = filling {
    type = structures.exception;
    value = { };
  };
in
[
  {
    name = "a palette states every color and the colors of its states";
    outcome = errors structures.palette palette;
    expectation = [ ];
  }
  {
    name = "a palette without the warning of its states misses a field";
    outcome = errors structures.palette (
      palette // { states = removeAttrs states [ "warning" ]; }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a palette without the colors of the terminal misses a field";
    outcome = errors structures.palette (removeAttrs palette [ "terminal" ]);
    expectation = [ "field_absence" ];
  }
  {
    name = "the terminal colors of a palette state all eight colors";
    outcome = errors structures.palette (
      palette
      // {
        terminal = terminal // {
          bright_colors = removeAttrs terminal_colors [ "cyan" ];
        };
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "the marks of the terminal are a list of colors, never one color";
    outcome = errors structures.palette (
      palette
      // {
        terminal = terminal // {
          marks = "#bb0000";
        };
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the text of a palette fills every placeholder of the terminal";
    outcome = core.appearance.palette_text palette terminal_template;
    expectation = "#000000 #111111 #ffffff #aa0000 #00aa00 #0000aa #aaaa00";
  }
  {
    name = "a palette without the terminal fills the placeholders of its roles";
    outcome = core.appearance.palette_text (removeAttrs palette [
      "terminal"
    ]) "@accent@ @error@";
    expectation = "#ff0000 #ff0000";
  }
  {
    name = "an exception leaves the colors and the marks of the terminal out";
    outcome = {
      inherit (empty_exception.theme.palette.terminal) marks;
      black = empty_exception.theme.palette.terminal.regular_colors.black;
      focus = empty_exception.theme.palette.terminal.tabs.focus;
    };
    expectation = {
      marks = null;
      black = null;
      focus = null;
    };
  }
  {
    name = "an exception states a single color of the terminal";
    outcome = exception_errors {
      theme.palette.terminal.bright_colors.white = "#ffffff";
    };
    expectation = [ ];
  }
  {
    name = "an exception names no ninth color of the terminal";
    outcome = exception_errors {
      theme.palette.terminal.regular_colors.orange = "#ff8800";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "the mode of a theme is a mode, never a bare adjective";
    outcome = errors core.appearance.mode "dark";
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a font states its family, its size, its package, its file and its features";
    outcome = errors structures.font {
      family = "Iosevka";
      size = 12;
      package = font_package;
      file = "/fonts/iosevka/Iosevka-Regular.ttf";
      features = font_features;
    };
    expectation = [ ];
  }
  {
    name = "a font without its features misses a field";
    outcome = errors structures.font {
      family = "Iosevka";
      size = 12;
      package = font_package;
      file = "/fonts/iosevka/Iosevka-Regular.ttf";
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a feature of a font is a boolean, never a presence";
    outcome = errors structures.font {
      family = "Iosevka";
      size = 12;
      package = font_package;
      file = "/fonts/iosevka/Iosevka-Regular.ttf";
      features = font_features // {
        ligatures = "presence";
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a palette without its surface misses a field";
    outcome = errors structures.palette (removeAttrs palette [ "surface" ]);
    expectation = [ "field_absence" ];
  }
  {
    name = "an exception declines the theme by its absence, null";
    outcome = exception_errors { theme = null; };
    expectation = [ ];
  }
  {
    name = "an exception declines a font, the cursor and the icons by their absence, null";
    outcome = exception_errors {
      fonts.monospace = null;
      cursor = null;
      icons = null;
    };
    expectation = [ ];
  }
  {
    name = "an exception knows no field presence, since its absence is null";
    outcome = exception_errors { theme.presence = "absence"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "an exception states the corner radius of the theme";
    outcome = exception_errors { theme.shape.corner_radius = 8; };
    expectation = [ ];
  }
  {
    name = "a shape states no corner radius by default";
    outcome = filling {
      type = structures.shape;
      value = { };
    };
    expectation.corner_radius = null;
  }
  {
    name = "the size of a font is twelve points by default";
    outcome = filling {
      type = structures.font_settings;
      value = { };
    };
    expectation.size = 12;
  }
  {
    name = "an exception of the appearance leaves every field out by default";
    outcome = {
      inherit (empty_exception) cursor icons fonts;
      theme = removeAttrs empty_exception.theme [ "palette" ];
    };
    expectation = {
      cursor = {
        name = null;
        size = null;
      };
      icons = {
        name = null;
      };
      fonts = {
        text = font_exception;
        monospace = font_exception;
        symbols = font_exception;
        serif = font_exception;
      };
      theme = {
        name = null;
        mode = null;
        shape.corner_radius = null;
      };
    };
  }
  {
    name = "an exception states the name of the theme of icons alone";
    outcome = exception_errors { icons.name = "Papirus-Light"; };
    expectation = [ ];
  }
  {
    name = "an exception names a package of the icons never, only their name";
    outcome = exception_errors { icons.package = font_package; };
    expectation = [ "field_excess" ];
  }
  {
    name = "an exception leaves every color of the palette out by default";
    outcome = empty_exception.theme.palette.states.warning;
    expectation = null;
  }
  {
    name = "an exception states the size of the monospaced font alone";
    outcome = exception_errors { fonts.monospace.size = 14; };
    expectation = [ ];
  }
  {
    name = "an exception states a color of the theme";
    outcome = exception_errors { theme.palette.states.error = "#ff0000"; };
    expectation = [ ];
  }
  {
    name = "an exception states no file of the theme, which knows no program";
    outcome = exception_errors { theme.files.kitty = "/themes/night.conf"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the text of a palette fills every placeholder of a color";
    outcome = core.appearance.palette_text {
      background = "#000000";
      foreground = "#111111";
      accent = "#222222";
      selection = "#333333";
      surface = "#bbbbbb";
      border = "#444444";
      shadow = "#555555";
      subtext = "#666666";
      hint = "#6a6a6a";
      highlight = "#777777";
      overlay = "#00000080";
      states = {
        error = "#888888";
        success = "#999999";
        warning = "#aaaaaa";
      };
    } palette_template;
    expectation = palette_colors;
  }
  {
    name = "an exception of a use the appearance does not know is refused";
    outcome = exception_errors { fonts.headings.size = 14; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the size in an exception is a number, never a text";
    outcome = exception_errors { cursor.size = "large"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an exception names a package of a font never, only its family";
    outcome = exception_errors { fonts.text.package = font_package; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a font adapter offers its family, the size of its port and its package";
    outcome =
      let
        font_port = core.module_system.port {
          adapters = core.module_system.cardinality.optional;
          adapter_cost = core.module_system.cost.activation;
          settings = structures.font_settings;
          interface = structures.font;
        };
        font_package = derivation {
          name = "font";
          system = "x86_64-linux";
          builder = "/bin/sh";
        };
        font = core.appearance.font_adapter {
          port = font_port;
          name = "sample_font";
          family = "Sample";
          package = font_package;
          file = "share/fonts/Sample-Regular.ttf";
          features = font_features;
        };
        outcome = font.implementation {
          node.size = 13;
          settings.package = font_package;
        };
      in
      {
        inherit (font) name;
        inherit (outcome.interface) family size features;
        package = outcome.interface.package == font_package;
        file =
          outcome.interface.file == "${font_package}/share/fonts/Sample-Regular.ttf";
      };
    expectation = {
      name = "sample_font";
      family = "Sample";
      size = 13;
      package = true;
      file = true;
      features = font_features;
    };
  }
  {
    name = "the interface every user shares is the interface of the machine";
    outcome = core.appearance.shared_interface {
      alice.name = "Bibata-Modern-Classic";
      bob.name = "Bibata-Modern-Classic";
    };
    expectation.name = "Bibata-Modern-Classic";
  }
  {
    name = "users that differ or no user share no interface";
    outcome = map core.appearance.shared_interface [
      {
        alice.name = "Bibata-Modern-Classic";
        bob.name = "Bibata-Modern-Ice";
      }
      { }
    ];
    expectation = [
      null
      null
    ];
  }
  {
    name = "the nearest color is the name whose channels come closest";
    outcome = core.appearance.nearest_color {
      blue = "#3584e4";
      red = "#e62d42";
      slate = "#6f8396";
    } "#8aadf4";
    expectation = "blue";
  }
  {
    name = "an exact color is its own nearest color, in capitals as well";
    outcome = core.appearance.nearest_color {
      blue = "#3584E4";
      red = "#e62d42";
    } "#E62D42";
    expectation = "red";
  }
  {
    name = "the first name in order is the nearest of two equally close colors";
    outcome = core.appearance.nearest_color {
      dark = "#000000";
      light = "#202020";
    } "#101010";
    expectation = "dark";
  }
]
