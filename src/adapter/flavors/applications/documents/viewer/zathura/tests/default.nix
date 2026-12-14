{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling packages type;
  inherit (builtins) readFile replaceStrings;
  inherit (packages) writeText;
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    ;
  inherit (cymenixos.tree) nodes;
  adapter = nodes."flavors/applications/documents/viewer".adapters.zathura;
  applications.documents.viewer.adapter = [ "zathura" ];
  key = "documents.viewer.adapters.zathura";
  default_viewer = instance { inherit applications key; };
  inherit (default_viewer) interface;
  homes = default_viewer.realization.home;
  configuration_path = ".config/zathura/zathurarc";
  colors_template = readFile ../foreign_code/colors.zathurarc;
  default_options = ''
    set page-h-padding	"1"
    set page-v-padding	"1"
    set selection-clipboard	"primary"
    set statusbar-h-padding	"8"
    set statusbar-v-padding	"2"
    set synctex	"true"
    set sandbox	"normal"
  '';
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
  outcome_source =
    {
      node_value ? { },
      settings_value ? { },
      theme ? null,
      font ? null,
      editors ? { },
    }:
    let
      outcome = adapter.implementation {
        node = filling {
          type = adapter.port.settings;
          value = node_value;
        };
        settings = filling {
          type = adapter.settings;
          value = settings_value;
        };
        entries.adapter = "zathura";
        dependencies = {
          inherit theme editors;
          fonts.monospace = font;
        };
      };
    in
    file_source configuration_path outcome.interface.realization.home;
  theme_colors =
    replaceStrings
      [
        "@background@"
        "@foreground@"
        "@selection@"
        "@border@"
        "@accent@"
        "@error@"
        "@warning@"
      ]
      [
        "#000000"
        "#ffffff"
        "#111111"
        "#222222"
        "#0000ff"
        "#ff0000"
        "#ffff00"
      ]
      colors_template;
  font = {
    family = "Fixture Mono";
    size = 11;
  };
  font_options = ''
    set font	"Fixture Mono 11"
  ''
  + default_options;
  text_argument = text: {
    variant = "text";
    inherit text;
  };
  position_editor = {
    position.invocation = {
      program = "editor";
      arguments = map text_argument [
        "+@line@"
        "@file@"
      ];
    };
    default_selection = true;
  };
  position_options = default_options + ''
    set synctex-editor-command	"editor '+%{line}' '%{input}'"
  '';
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
    outcome = entry_paths "files" homes;
    expectation = [ configuration_path ];
  }
  {
    name = "zathura installs its program with its plugins for its user";
    outcome = program_names homes;
    expectation = [ "zathura-with-plugins" ];
  }
  {
    name = "zathura opens PDF from the desktop entry its package ships for it";
    outcome = interface;
    expectation = {
      default_selection = false;
      aliases = { };
      application = {
        command = "zathura";
        media_types = [ "application/pdf" ];
      };
    };
  }
  {
    name = "zathura offers Linux its desktop entry";
    outcome = default_viewer.realization.applications;
    expectation = [
      {
        command = "zathura";
        desktop_entry = "org.pwmt.zathura-pdf-mupdf.desktop";
        window_class = null;
      }
    ];
  }
  {
    name = "without settings the configuration of zathura states the defaults of zathura";
    outcome = file_source configuration_path homes;
    expectation = "${writeText "zathurarc" default_options}";
  }
  {
    name = "the colors of the palette come first in the configuration, the options after";
    outcome = outcome_source { theme = { inherit palette; }; };
    expectation = "${writeText "zathurarc" (theme_colors + default_options)}";
  }
  {
    name = "the monospace font of the account reaches the configuration";
    outcome = outcome_source { inherit font; };
    expectation = "${writeText "zathurarc" font_options}";
  }
  {
    name = "the exception of the font at the viewer replaces its family and size";
    outcome = outcome_source {
      inherit font;
      node_value.appearance.fonts.monospace = {
        family = "monospace";
        size = 9;
      };
    };
    expectation = "${writeText "zathurarc" (
      replaceStrings [ "Fixture Mono 11" ] [ "monospace 9" ] font_options
    )}";
  }
  {
    name = "an absence of the font at the viewer leaves the font to zathura";
    outcome = outcome_source {
      inherit font;
      node_value.appearance.fonts.monospace = null;
    };
    expectation = "${writeText "zathurarc" default_options}";
  }
  {
    name = "the default editor of the account runs the inverse search at its position";
    outcome = outcome_source { editors.fixture = position_editor; };
    expectation = "${writeText "zathurarc" position_options}";
  }
  {
    name = "a stated command of the inverse search replaces the position of the editor";
    outcome = outcome_source {
      editors.fixture = position_editor;
      settings_value.synctex.command = "custom %{line} %{input}";
    };
    expectation = "${writeText "zathurarc" (
      default_options
      + ''
        set synctex-editor-command	"custom %{line} %{input}"
      ''
    )}";
  }
  {
    name = "an absence of the editor in synctex leaves zathura without the position of the editor";
    outcome = outcome_source {
      editors.fixture = position_editor;
      settings_value.synctex.editor = false;
    };
    expectation = "${writeText "zathurarc" default_options}";
  }
  {
    name = "a sandbox of null turns the sandbox of zathura off";
    outcome = outcome_source { settings_value.sandbox = null; };
    expectation = "${writeText "zathurarc" (
      replaceStrings [ "normal" ] [ "none" ] default_options
    )}";
  }
  {
    name = "an editor without a position leaves zathura without an inverse search";
    outcome = outcome_source {
      editors.fixture = {
        position = null;
        default_selection = true;
      };
    };
    expectation = "${writeText "zathurarc" default_options}";
  }
  {
    name =
      "a declared selection, padding, inverse search, sandbox and bindings reach the"
      + " configuration";
    outcome = outcome_source {
      node_value.selection.target = "clipboard";
      settings_value = {
        padding.status_bar = {
          horizontal_edges = 0;
          vertical_edges = 0;
        };
        synctex.command = "nvim --headless -c \"VimtexInverseSearch %{line} '%{input}'\"";
        sandbox = "strict_restriction";
        bindings = {
          d = "scroll half-down";
          D = "toggle_page_mode";
        };
      };
    };
    expectation = "${writeText "zathurarc" ''
      set page-h-padding	"1"
      set page-v-padding	"1"
      set selection-clipboard	"clipboard"
      set statusbar-h-padding	"0"
      set statusbar-v-padding	"0"
      set synctex	"true"
      set sandbox	"strict"
      set synctex-editor-command	"nvim --headless -c \"VimtexInverseSearch %{line} '%{input}'\""
      map D	toggle_page_mode
      map d	scroll half-down
    ''}";
  }
  {
    name = "zathura has no command for the inverse search and no bindings by default";
    outcome =
      let
        settings = filling {
          type = adapter.settings;
          value = { };
        };
      in
      {
        inherit (settings) bindings;
        inherit (settings.synctex) command;
      };
    expectation = {
      bindings = { };
      command = null;
    };
  }
  {
    name = "the package of zathura is a derivation, never a text";
    outcome = settings_errors { package = "zathura"; };
    expectation = [ "type_mismatch" ];
  }
]
