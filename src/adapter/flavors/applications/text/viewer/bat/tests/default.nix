{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (builtins) match readFile;
  inherit (cymenixos.packages) writeText;
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    ;
  adapter = cymenixos.tree.nodes."flavors/applications/text/viewer".adapters.bat;
  applications.text.viewer.adapter = [ "bat" ];
  key = "text.viewer.adapters.bat";
  default_viewer = instance { inherit applications key; };
  homes = default_viewer.realization.home;
  invocation_summary = invocation: {
    program = builtins.match ".*/bin/bat-cache" invocation.program != null;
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
  theme_homes = theme_outcome.interface.realization.home;
  theme_source = file_source ".config/bat/themes/palette.tmTheme" theme_homes;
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
    outcome = program_names homes;
    expectation = [ "bat" ];
  }
  {
    name = "bat shows a file of text with its syntax in color, also in a pipe";
    outcome = default_viewer.interface;
    expectation = {
      default_selection = false;
      aliases = { };
      application = {
        command = "bat --color=always";
        media_types = [ "text/plain" ];
      };
    };
  }
  {
    name = "bat offers Linux no desktop entry and no class of a window";
    outcome = default_viewer.realization ? applications;
    expectation = false;
  }
  {
    name = "bat renews its cache in an invocation of the activation of its user";
    outcome = map invocation_summary (
      cymenixos.linux.field_values [ "activation" ] homes
    );
    expectation = [
      {
        program = true;
      }
    ];
  }
  {
    name = "bat writes no file without a theme";
    outcome = cymenixos.linux.field_values [ "files" ] homes;
    expectation = [ ];
  }
  {
    name = "bat writes its configuration and the theme built from the palette";
    outcome = entry_paths "files" theme_homes;
    expectation = [
      ".config/bat/config"
      ".config/bat/themes/palette.tmTheme"
    ];
  }
  {
    name = "the configuration of bat names the theme palette";
    outcome = readFile (file_source ".config/bat/config" theme_homes);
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
