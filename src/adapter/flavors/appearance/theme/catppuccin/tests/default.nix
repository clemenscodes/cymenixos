{ cymenixos, platform, ... }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree) nodes;
  inherit (builtins) attrNames;
  catppuccin = nodes."flavors/appearance/theme".adapters.catppuccin;
  error_variant = stated_error: stated_error.variant;
  settings_errors =
    value:
    map error_variant (
      type.errors {
        type = catppuccin.settings;
        inherit value;
      }
    );
  filled_settings =
    value:
    filling {
      type = catppuccin.settings;
      inherit value;
    };
  outcome =
    value:
    catppuccin.implementation {
      node.shape.corner_radius = null;
      settings = filled_settings value;
    };
  interface = value: (outcome value).interface;
  flavor_interface = flavor: interface { inherit flavor; };
  flavor_names = [
    "latte"
    "frappe"
    "macchiato"
    "mocha"
  ];
  interface_name = flavor: (flavor_interface flavor).name;
  interface_mode = flavor: (flavor_interface flavor).mode;
  background = flavor: (flavor_interface flavor).palette.background;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  theme_flavor.appearance.theme.adapter = "catppuccin";
  latte_theme.appearance.theme.adapters.catppuccin.flavor = "latte";
  theme_instance =
    arguments:
    fixture.instance (
      {
        flavor = theme_flavor;
        scope = "appearance";
        key = "theme";
      }
      // arguments
    );
  alice_mode =
    user:
    (theme_instance {
      alice = latte_theme;
      inherit user;
    }).interface.mode;
in
[
  {
    name = "catppuccin is macchiato with the accent blue by default";
    outcome = filled_settings { };
    expectation = {
      flavor = "macchiato";
      accent = "blue";
    };
  }
  {
    name = "a flavor that catppuccin does not know is no setting";
    outcome = settings_errors { flavor = "espresso"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an accent that catppuccin does not know is no setting";
    outcome = settings_errors { accent = "black"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the interface of catppuccin conforms to the port of the theme";
    outcome = type.errors {
      type = catppuccin.port.interface;
      value = interface { };
    };
    expectation = [ ];
  }
  {
    name = "the name of the theme states the flavor";
    outcome = map interface_name flavor_names;
    expectation = [
      "Catppuccin Latte"
      "Catppuccin Frappe"
      "Catppuccin Macchiato"
      "Catppuccin Mocha"
    ];
  }
  {
    name = "latte is the one light flavor";
    outcome = map interface_mode flavor_names;
    expectation = [
      "light_mode"
      "dark_mode"
      "dark_mode"
      "dark_mode"
    ];
  }
  {
    name = "the background of the palette is the base of the flavor";
    outcome = map background flavor_names;
    expectation = [
      "#eff1f5"
      "#303446"
      "#24273a"
      "#1e1e2e"
    ];
  }
  {
    name = "the accent of the palette is the color the setting names";
    outcome = (interface { accent = "mauve"; }).palette.accent;
    expectation = "#c6a0f6";
  }
  {
    name = "the states of the palette are red, green and yellow";
    outcome = (flavor_interface "mocha").palette.states;
    expectation = {
      error = "#f38ba8";
      success = "#a6e3a1";
      warning = "#f9e2af";
    };
  }
  {
    name = "the terminal colors of macchiato are those of catppuccin for kitty";
    outcome = (flavor_interface "macchiato").palette.terminal;
    expectation = {
      regular_colors = {
        black = "#494d64";
        red = "#ed8796";
        green = "#a6da95";
        yellow = "#eed49f";
        blue = "#8aadf4";
        magenta = "#f5bde6";
        cyan = "#8bd5ca";
        white = "#b8c0e0";
      };
      bright_colors = {
        black = "#5b6078";
        red = "#ed8796";
        green = "#a6da95";
        yellow = "#eed49f";
        blue = "#8aadf4";
        magenta = "#f5bde6";
        cyan = "#8bd5ca";
        white = "#a5adcb";
      };
      borders = {
        focus = "#b7bdf8";
        rest = "#6e738d";
      };
      tabs = {
        focus = "#c6a0f6";
        rest = "#1e2030";
      };
      marks = [
        "#b7bdf8"
        "#c6a0f6"
        "#7dc4e4"
      ];
    };
  }
  {
    name = "the blue of the terminal stays blue whatever the accent";
    outcome =
      (interface { accent = "mauve"; }).palette.terminal.regular_colors.blue;
    expectation = "#8aadf4";
  }
  {
    name = "catppuccin offers its name, its identity, its mode, its palette and its shape alone";
    outcome = attrNames (interface { });
    expectation = [
      "identity"
      "mode"
      "name"
      "palette"
      "shape"
    ];
  }
  {
    name = "the identity of catppuccin names its family, its flavor and its accent";
    outcome =
      (interface {
        flavor = "mocha";
        accent = "mauve";
      }).identity;
    expectation = {
      family = "catppuccin";
      variant = "mocha";
      accent = "mauve";
    };
  }
  {
    name = "the surface of the palette is the mantle of the flavor";
    outcome = (flavor_interface "macchiato").palette.surface;
    expectation = "#1e2030";
  }
  {
    name = "the overlay of the palette is the crust of the flavor at half its opacity";
    outcome = (flavor_interface "macchiato").palette.overlay;
    expectation = "#18192680";
  }
  {
    name = "catppuccin keeps the corner radius the port states";
    outcome =
      (catppuccin.implementation {
        node.shape.corner_radius = 8;
        settings = filled_settings { };
      }).interface.shape;
    expectation.corner_radius = 8;
  }
  {
    name = "catppuccin contributes to no port";
    outcome = (outcome { }).contributions or [ ];
    expectation = [ ];
  }
  {
    name = "a machine with catppuccin as the theme of alice and bob assembles";
    outcome = (theme_instance { }).errors;
    expectation = [ ];
  }
  {
    name = "the flavor alice prefers wins, and bob keeps macchiato";
    outcome = {
      alice = alice_mode "alice";
      bob = alice_mode "bob";
    };
    expectation = {
      alice = "light_mode";
      bob = "dark_mode";
    };
  }
]
