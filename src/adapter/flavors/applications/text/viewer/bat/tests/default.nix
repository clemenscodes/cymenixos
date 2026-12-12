{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins) match readFile;
  inherit (cymenixos.packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    implementation_values
    ;
  adapter = cymenixos.tree.nodes."flavors/applications/text/viewer".adapters.bat;
  applications.text.viewer.adapter = [ "bat" ];
  key = "text.viewer.adapters.bat";
  default_viewer = instance { inherit applications key; };
  inherit (default_viewer) contributions;
  step_summary = step: {
    inherit (step) name;
    program = builtins.match ".*/bin/bat-cache" step.invocation.program != null;
  };
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
  filled_node = filling {
    type = adapter.port.settings;
    value = { };
  };
  theme_outcome = adapter.implementation {
    node = filled_node;
    settings = filled_settings;
    entries.adapter = "bat";
    dependencies.theme = { inherit palette; };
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
    states = {
      error = "#ff0000";
      success = "#00ff00";
      warning = "#ffff00";
    };
  };
  theme_contributions = implementation_values theme_outcome;
  theme_source = file_source ".config/bat/themes/palette.tmTheme" theme_contributions;
  theme_template = readFile ../foreign_code/palette.tmTheme;
  theme_text = cymenixos.appearance.palette_text palette theme_template;
  theme_file = writeText "palette.tmTheme" theme_text;
  scope_color =
    scope:
    match ".*<string>${scope}</string>[^#]*<string>(#[0-9a-f]+)</string>.*" theme_text;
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
    name = "a machine whose flavor names bat assembles without errors";
    outcome = map cymenixos.error.description default_viewer.errors;
    expectation = [ ];
  }
  {
    name = "bat installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "bat" ];
  }
  {
    name = "bat shows a file of text with its syntax in color, also in a pipe";
    outcome = default_viewer.interface;
    expectation.default = false;
    expectation.application = {
      command = "bat --color=always";
      desktop_entry = null;
      window_class = null;
      media_types = [ "text/plain" ];
    };
  }
  {
    name = "bat renews its cache in a step of the activation of its user";
    outcome = map step_summary (
      contribution.values [
        "activation"
        "steps"
      ] contributions
    );
    expectation = [
      {
        name = "bat_cache";
        program = true;
      }
    ];
  }
  {
    name = "bat writes no file without a theme";
    outcome = contribution.values [ "files" ] contributions;
    expectation = [ ];
  }
  {
    name = "bat writes its configuration and the theme built from the palette";
    outcome = entry_paths "files" theme_contributions;
    expectation = [
      ".config/bat/config"
      ".config/bat/themes/palette.tmTheme"
    ];
  }
  {
    name = "the configuration of bat names the theme palette";
    outcome = readFile (file_source ".config/bat/config" theme_contributions);
    expectation = "--theme='palette'\n";
  }
  {
    name = "the theme of bat is the template of its theme filled with the palette";
    outcome = theme_source;
    expectation = "${theme_file}";
  }
  {
    name = "the theme of bat colors comments, strings and keywords from the palette";
    outcome = map scope_color [
      "comment"
      "string"
      "keyword, storage"
    ];
    expectation = [
      [ "#444444" ]
      [ "#00ff00" ]
      [ "#0000ff" ]
    ];
  }
  {
    name = "the package of bat is a derivation, never a text";
    outcome = settings_errors { package = "bat"; };
    expectation = [ "type_mismatch" ];
  }
]
