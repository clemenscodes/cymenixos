{ cymenixos, platform }:
let
  inherit (cymenixos) filling packages type;
  inherit (builtins)
    match
    readFile
    replaceStrings
    stringLength
    substring
    ;
  inherit (packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    implementation_values
    ;
  inherit (cymenixos.tree) nodes;
  adapter = nodes."flavors/applications/documents/viewer".adapters.zathura;
  applications.documents.viewer.adapter = "zathura";
  key = "documents.viewer";
  default_viewer = instance { inherit applications key; };
  inherit (default_viewer) contributions interface;
  configuration_path = ".config/zathura/zathurarc";
  foreign_text = readFile ../foreign_code/zathurarc;
  synctex_template = readFile ../foreign_code/synctex_editor;
  synctex_text = replaceStrings [ "@editor@" ] [ "nvim" ] synctex_template;
  editor_applications = applications // {
    text.editors = {
      default_editor = "daily_editor";
      daily_editor.adapter = "neovim";
    };
  };
  editor_contributions =
    (instance {
      applications = editor_applications;
      inherit key;
    }).contributions;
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
    dependencies = {
      theme.palette = {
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
      editors = null;
    };
  };
  theme_values = implementation_values theme_outcome;
  theme_text = readFile (file_source configuration_path theme_values);
  theme_tail = substring (
    stringLength theme_text - stringLength foreign_text
  ) (stringLength foreign_text) theme_text;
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
    name = "a machine whose flavor names zathura assembles without errors";
    outcome = map cymenixos.error.description default_viewer.errors;
    expectation = [ ];
  }
  {
    name = "zathura places its configuration in the home";
    outcome = entry_paths "files" contributions;
    expectation = [ configuration_path ];
  }
  {
    name = "zathura installs its program with its plugins for its user";
    outcome = program_names contributions;
    expectation = [ "zathura-with-plugins" ];
  }
  {
    name = "zathura opens PDF from the desktop entry its package ships for it";
    outcome = interface;
    expectation.application = {
      command = "zathura";
      desktop_entry = "org.pwmt.zathura-pdf-mupdf.desktop";
      media_types = [ "application/pdf" ];
    };
  }
  {
    name = "without a theme the configuration of zathura is its foreign text";
    outcome = file_source configuration_path contributions;
    expectation = "${writeText "zathurarc" foreign_text}";
  }
  {
    name = "the default editor of the person serves the inverse search of synctex";
    outcome = file_source configuration_path editor_contributions;
    expectation = "${writeText "zathurarc" (foreign_text + synctex_text)}";
  }
  {
    name = "the colors of the palette come first in the configuration, the foreign text after";
    outcome = {
      background = match "set default-bg \"(#[0-9a-f]+)\"\n.*" theme_text;
      highlight = match ".*\nset highlight-color \"(#[0-9a-f]+)\"\n.*" theme_text;
      foreign_text = theme_tail == foreign_text;
    };
    expectation = {
      background = [ "#000000" ];
      highlight = [ "#ffff00" ];
      foreign_text = true;
    };
  }
  {
    name = "the package of zathura is a derivation, never a text";
    outcome = settings_errors { package = "zathura"; };
    expectation = [ "type_mismatch" ];
  }
]
