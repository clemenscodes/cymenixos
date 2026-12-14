{ cymenixos, ... }:
let
  inherit (builtins) removeAttrs;
  inherit (cymenixos) type;
  theme = import ../. { inherit cymenixos; };
  error_variant = stated_error: stated_error.variant;
  errors =
    value:
    map error_variant (
      type.errors {
        type = theme.interface;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
  states = {
    error = "#ff0000";
    success = "#00ff00";
    warning = "#ffff00";
  };
  terminal_colors = {
    black = "#000000";
    red = "#ff0000";
    green = "#00ff00";
    yellow = "#ffff00";
    blue = "#0000ff";
    magenta = "#ff00ff";
    cyan = "#00ffff";
    white = "#ffffff";
  };
  window_colors = {
    focus = "#666666";
    rest = "#777777";
  };
  terminal = {
    regular_colors = terminal_colors;
    bright_colors = terminal_colors;
    borders = window_colors;
    tabs = window_colors;
    marks = [ "#888888" ];
  };
  palette = {
    background = "#000000";
    foreground = "#ffffff";
    accent = "#ff0000";
    selection = "#111111";
    surface = "#121212";
    overlay = "#00000080";
    border = "#222222";
    shadow = "#333333";
    subtext = "#444444";
    hint = "#4a4a4a";
    highlight = "#555555";
    inherit states terminal;
  };
  interface = {
    name = "Night";
    mode = "dark_mode";
    shape.corner_radius = null;
    inherit palette;
  };
  partial_states = removeAttrs states [ "warning" ];
  partial_palette = removeAttrs palette [ "states" ];
in
[
  {
    name = "the theme of a flavor is an option";
    outcome = theme.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the theme costs an activation";
    outcome = theme.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the theme is a role of a user";
    outcome = map marker_name theme.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the theme has no entry";
    outcome = theme.entry;
    expectation = null;
  }
  {
    name = "a theme states its name, its mode, its palette and its shape";
    outcome = errors interface;
    expectation = [ ];
  }
  {
    name = "the mode of a theme is a mode, never a bare adjective";
    outcome = errors (interface // { mode = "dark"; });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a theme without its palette misses a field";
    outcome = errors (removeAttrs interface [ "palette" ]);
    expectation = [ "field_absence" ];
  }
  {
    name = "a theme offers no file, extension or name of a program";
    outcome = errors (interface // { files.kitty = "/themes/night.conf"; });
    expectation = [ "field_excess" ];
  }
  {
    name = "a palette without the colors of its states misses a field";
    outcome = errors (interface // { palette = partial_palette; });
    expectation = [ "field_absence" ];
  }
  {
    name = "the states of a palette without its warning miss a field";
    outcome = errors (
      interface
      // {
        palette = palette // {
          states = partial_states;
        };
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a palette without the colors of the terminal misses a field";
    outcome = errors (
      interface // { palette = removeAttrs palette [ "terminal" ]; }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a theme states no identity of its adapter";
    outcome = errors (
      interface
      // {
        identity = {
          family = "night";
          variant = "dark";
          accent = "red";
        };
      }
    );
    expectation = [ "field_excess" ];
  }
  {
    name = "the theme states no corner radius by default";
    outcome =
      (cymenixos.filling {
        type = theme.settings;
        value = { };
      }).shape.corner_radius;
    expectation = null;
  }
  {
    name = "the corner radius of a theme is a number, never a text";
    outcome = map error_variant (
      type.errors {
        type = theme.settings;
        value.shape.corner_radius = "round";
      }
    );
    expectation = [ "type_mismatch" ];
  }
]
