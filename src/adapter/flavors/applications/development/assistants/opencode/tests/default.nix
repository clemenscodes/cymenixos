{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (builtins) match;
  inherit (fixture) instance program_names entry_paths;
  key = "development.assistants.adapters.opencode";
  port_node = cymenixos.tree.nodes."flavors/applications/development/assistants";
  adapter = port_node.adapters.opencode;
  stub_packages = cymenixos.packages // {
    writeText = _: text: text;
  };
  text_adapter = import ../. {
    cymenixos = cymenixos // {
      packages = stub_packages;
    };
  };
  assistants.adapter = [ "opencode" ];
  plain_instance = instance {
    applications.development = { inherit assistants; };
    inherit key;
  };
  themed_instance = instance {
    applications.development = { inherit assistants; };
    flavor.appearance.theme.adapter = "catppuccin";
    inherit key;
  };
  theme_path = "preferences.alice.flavors.console.appearance.theme";
  themed_machine = fixture.machine {
    applications.development = { inherit assistants; };
    flavor.appearance.theme.adapter = "catppuccin";
  };
  flavor_theme = themed_machine.outcome.interfaces.${theme_path};
  states = {
    error = "#ff0000";
    success = "#00ff00";
    warning = "#ffff00";
  };
  palette = {
    background = "#000000";
    foreground = "#ffffff";
    accent = "#0000ff";
    selection = "#111111";
    border = "#222222";
    shadow = "#333333";
    subtext = "#444444";
    highlight = "#555555";
    inherit states;
  };
  palette_theme = stated_palette: {
    name = "Night";
    mode = "dark_mode";
    palette = stated_palette;
  };
  settings =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  node =
    value:
    filling {
      type = port_node.port.settings;
      inherit value;
    };
  text_homes =
    node_value: settings_value: theme:
    let
      outcome = text_adapter.implementation {
        node = node node_value;
        settings = settings settings_value;
        dependencies = { inherit theme; };
      };
    in
    outcome.interface.realization.home;
  palette_homes =
    stated_palette: text_homes { } { } (palette_theme stated_palette);
  exception = {
    appearance.theme.palette.accent = "#102030";
  };
  theme_color =
    name: homes:
    match ".*\"${name}\": \"([^\"]*)\".*" (
      fixture.file_source ".config/opencode/themes/palette.json" homes
    );
  instructions = {
    instructions = "Be brief.";
  };
  instructed_instance = instance {
    applications.development.assistants = {
      adapter = [ "opencode" ];
    }
    // instructions;
    inherit key;
  };
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor with opencode assembles without an error";
    outcome = plain_instance.errors;
    expectation = [ ];
  }
  {
    name = "opencode is a program of the account";
    outcome = program_names plain_instance.realization.home;
    expectation = [ "opencode" ];
  }
  {
    name = "opencode places no file without a theme and without instructions";
    outcome = entry_paths "files" plain_instance.realization.home;
    expectation = [ ];
  }
  {
    name = "the theme of the flavor becomes the theme of OpenCode built from its palette";
    outcome = entry_paths "files" themed_instance.realization.home;
    expectation = [
      ".config/opencode/themes/palette.json"
      ".config/opencode/tui.json"
    ];
  }
  {
    name = "the accent of the palette is the primary color of OpenCode";
    outcome = {
      theme = theme_color "primary" (text_homes { } { } flavor_theme);
      palette = theme_color "primary" (palette_homes palette);
    };
    expectation = {
      theme = [ "#8aadf4" ];
      palette = [ "#0000ff" ];
    };
  }
  {
    name = "the exception of the appearance of the assistant wins over the theme";
    outcome = theme_color "primary" (text_homes { } exception flavor_theme);
    expectation = [ "#102030" ];
  }
  {
    name = "the instructions of the role are AGENTS.md of OpenCode";
    outcome = {
      paths = entry_paths "files" instructed_instance.realization.home;
      text = fixture.file_source ".config/opencode/AGENTS.md" (
        text_homes instructions { } null
      );
    };
    expectation = {
      paths = [ ".config/opencode/AGENTS.md" ];
      text = "Be brief.";
    };
  }
  {
    name = "the package of opencode is a derivation, never a text";
    outcome = settings_errors { package = "opencode"; };
    expectation = [ "type_mismatch" ];
  }
]
