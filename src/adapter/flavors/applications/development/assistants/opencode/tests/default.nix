{ cymenixos, platform }:
let
  inherit (cymenixos) filling type;
  inherit (builtins) match readFile;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names entry_paths;
  key = "development.assistants.daily_assistant";
  port_node = cymenixos.tree.nodes."flavors/applications/development/assistants";
  adapter = port_node.adapters.opencode;
  assistants.daily_assistant.adapter = "opencode";
  plain_instance = instance {
    applications.development = { inherit assistants; };
    inherit key;
  };
  themed_instance = instance {
    applications.development = { inherit assistants; };
    flavor.appearance.theme.adapter = "catppuccin";
    inherit key;
  };
  exception_instance = instance {
    applications.development.assistants.daily_assistant = {
      adapter = "opencode";
      appearance.theme.palette.accent = "#102030";
    };
    flavor.appearance.theme.adapter = "catppuccin";
    inherit key;
  };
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
  settings = filling {
    type = adapter.settings;
    value = { };
  };
  node = filling {
    type = port_node.port.settings;
    value = { };
  };
  palette_contributions =
    stated_palette:
    let
      outcome = adapter.implementation {
        inherit node settings;
        dependencies.theme = palette_theme stated_palette;
      };
    in
    fixture.implementation_values outcome;
  theme_color =
    name: contributions:
    match ".*\"${name}\": \"([^\"]*)\".*" (
      readFile (
        fixture.file_source ".config/opencode/themes/palette.json" contributions
      )
    );
  instructed_instance = instance {
    applications.development.assistants.daily_assistant = {
      adapter = "opencode";
      instructions = "Be brief.";
    };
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
    name = "opencode is a program of the person";
    outcome = program_names plain_instance.contributions;
    expectation = [ "opencode" ];
  }
  {
    name = "opencode places no file without a theme and without instructions";
    outcome = entry_paths "files" plain_instance.contributions;
    expectation = [ ];
  }
  {
    name = "the theme of the flavor becomes the theme of OpenCode built from its palette";
    outcome = entry_paths "files" themed_instance.contributions;
    expectation = [
      ".config/opencode/themes/palette.json"
      ".config/opencode/tui.json"
    ];
  }
  {
    name = "the accent of the palette is the primary color of OpenCode";
    outcome = {
      theme = theme_color "primary" themed_instance.contributions;
      palette = theme_color "primary" (palette_contributions palette);
    };
    expectation = {
      theme = [ "#8aadf4" ];
      palette = [ "#0000ff" ];
    };
  }
  {
    name = "the exception of the appearance of the assistant wins over the theme";
    outcome = theme_color "primary" exception_instance.contributions;
    expectation = [ "#102030" ];
  }
  {
    name = "the instructions of the role are AGENTS.md of OpenCode";
    outcome = readFile (
      fixture.file_source ".config/opencode/AGENTS.md" instructed_instance.contributions
    );
    expectation = "Be brief.";
  }
  {
    name = "the package of opencode is a derivation, never a text";
    outcome = settings_errors { package = "opencode"; };
    expectation = [ "type_mismatch" ];
  }
]
