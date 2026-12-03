{ cymenixos, platform }:
let
  inherit (cymenixos)
    contribution
    filling
    packages
    type
    ;
  inherit (builtins)
    fromJSON
    length
    readFile
    toJSON
    unsafeDiscardStringContext
    ;
  inherit (packages) lib writeText;
  inherit (lib) const genAttrs recursiveUpdate;
  inherit (cymenixos.process) argument;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    implementation_values
    program_names
    entry_paths
    file_source
    session_variables
    ;
  adapter = cymenixos.tree.nodes."flavors/applications/text/editors".adapters.zed;
  applications.text.editors = {
    default_editor = "code_editor";
    code_editor.adapter = "zed";
  };
  key = "text.editors.code_editor";
  default_editor = instance { inherit applications key; };
  inherit (default_editor) contributions interface;
  persistence = contribution.values [
    "persistence"
    "directories"
  ] contributions;
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
  inherit (fixture) program_name;
  port_node =
    value:
    filling {
      type = adapter.port.settings;
      inherit value;
    };
  default_node = port_node { };
  exception_node = port_node {
    appearance.fonts = {
      monospace.size = 16;
      text.size = 16;
    };
  };
  node_outcome =
    node: dependencies:
    adapter.implementation {
      inherit node;
      settings = filled_settings;
      collection.default_editor = null;
      entries.editor = "code_editor";
      dependencies = {
        fonts = {
          monospace = null;
          text = null;
        };
        theme = null;
        clients = null;
        assistants = null;
      }
      // dependencies;
    };
  direct_outcome = node_outcome default_node;
  outcome_source =
    path: outcome: file_source path (implementation_values outcome);
  settings_path = ".config/zed/settings.json";
  tasks_path = ".config/zed/tasks.json";
  default_outcome = direct_outcome { };
  source_document =
    source: fromJSON (unsafeDiscardStringContext (readFile source));
  settings_document =
    outcome: source_document (outcome_source settings_path outcome);
  font_settings =
    outcome:
    let
      document = settings_document outcome;
    in
    {
      inherit (document) buffer_font_family buffer_font_size ui_font_size;
      terminal_font_family = document.terminal.font_family;
    };
  font = {
    family = "Lilex";
    size = 12;
  };
  large_font = font // {
    size = 20;
  };
  large_font_outcome = direct_outcome {
    fonts = {
      monospace = large_font;
      text = large_font;
    };
  };
  exception_large_font_outcome = node_outcome exception_node {
    fonts = {
      monospace = large_font;
      text = large_font;
    };
  };
  client_outcome = direct_outcome {
    clients = {
      settings.default_client = "daily_client";
      interfaces.daily_client.application.command = "lazygit";
    };
  };
  foreign_settings = fromJSON (readFile ../foreign_code/settings.json);
  extension_flags =
    extensions: genAttrs (filled_settings.extensions ++ extensions) (const true);
  expected_source =
    extensions: settings:
    let
      extension_settings.auto_install_extensions = extension_flags extensions;
      adapter_settings = extension_settings // settings;
      user_settings = recursiveUpdate foreign_settings adapter_settings;
    in
    "${writeText "settings.json" (toJSON user_settings)}";
  night_theme = {
    name = "Night";
    mode = "dark_mode";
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
  };
  theme_outcome = direct_outcome { theme = night_theme; };
  theme_exception_node = port_node {
    appearance.theme = {
      mode = "light_mode";
      palette.accent = "#102030";
    };
  };
  theme_exception_outcome = node_outcome theme_exception_node {
    theme = night_theme;
  };
  theme_summary =
    outcome:
    let
      document = settings_document outcome;
      overrides = document."experimental.theme_overrides";
    in
    {
      inherit (document.theme) mode;
      inherit (overrides) background;
      accent = overrides."text.accent";
    };
  agent_server = {
    program = "/bin/agent";
    arguments = [ (argument.text "--stdio") ];
    environment.AGENT_HOME = "/home/alice/.agent";
  };
  serverless_assistant.agent_server = null;
  assistant_collection = interfaces: {
    settings = { };
    entries = { };
    inherit interfaces;
  };
  server_outcome = direct_outcome {
    assistants = assistant_collection {
      coding_assistant = { inherit agent_server; };
      inherit serverless_assistant;
    };
  };
  serverless_outcome = direct_outcome {
    assistants = assistant_collection { inherit serverless_assistant; };
  };
  applications_instance = instance {
    applications = applications // {
      development.assistants.daily_assistant.adapter = "claude_code";
    };
    flavor.appearance.theme.adapter = "catppuccin";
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
    name = "a machine whose flavor names zed assembles without errors";
    outcome = map cymenixos.error.description default_editor.errors;
    expectation = [ ];
  }
  {
    name = "zed places its settings, its keys, its tasks and its debugger in the home";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".config/zed/settings.json"
      ".config/zed/keymap.json"
      ".config/zed/tasks.json"
      ".config/zed/debug.json"
    ];
  }
  {
    name = "zed installs its program and television for its user";
    outcome = program_names contributions;
    expectation = [
      "zed-editor"
      "television"
    ];
  }
  {
    name = "zed as the default editor states zeditor in EDITOR";
    outcome = session_variables contributions;
    expectation = [
      {
        name = "EDITOR";
        value = "zeditor";
        separator = null;
      }
    ];
  }
  {
    name = "zed beside another default editor states no EDITOR";
    outcome = session_variables (implementation_values default_outcome);
    expectation = [ ];
  }
  {
    name = "the data and the configuration of zed persist";
    outcome = persistence;
    expectation = [
      ".local/share/zed"
      ".config/zed"
    ];
  }
  {
    name = "zed is a window that compares two files and merges none";
    outcome = {
      inherit (interface) application surface;
      difference_files = interface.comparison.difference.files;
      inherit (interface.comparison) merge;
    };
    expectation = {
      application = {
        command = "zeditor";
        desktop_entry = "dev.zed.Zed.desktop";
        media_types = [ ];
      };
      surface = "window";
      difference_files = [
        "original"
        "revision"
      ];
      merge = null;
    };
  }
  {
    name = "zed installs twenty-eight extensions and finds three packages on its path";
    outcome = {
      extensions = length filled_settings.extensions;
      path_programs = map program_name filled_settings.path_programs;
    };
    expectation = {
      extensions = 28;
      path_programs = [
        "nil"
        "nixd"
        "television"
      ];
    };
  }
  {
    name = "zed states no font without the fonts of the appearance";
    outcome = settings_document default_outcome ? buffer_font_family;
    expectation = false;
  }
  {
    name = "the fonts of the appearance are the fonts of zed with their sizes";
    outcome = font_settings large_font_outcome;
    expectation = {
      buffer_font_family = "Lilex";
      buffer_font_size = 20;
      ui_font_size = 20;
      terminal_font_family = "Lilex";
    };
  }
  {
    name = "a size stated at the editor zed wins over the size of the appearance";
    outcome = font_settings exception_large_font_outcome;
    expectation = {
      buffer_font_family = "Lilex";
      buffer_font_size = 16;
      ui_font_size = 16;
      terminal_font_family = "Lilex";
    };
  }
  {
    name = "a default client of version control adds its task to zed";
    outcome =
      length (source_document (outcome_source tasks_path client_outcome))
      - length (source_document (outcome_source tasks_path default_outcome));
    expectation = 1;
  }
  {
    name = "zed states no theme of its own without a theme";
    outcome = outcome_source settings_path default_outcome;
    expectation = expected_source [ ] { };
  }
  {
    name = "the mode and the palette of the theme are the theme of zed";
    outcome = theme_summary theme_outcome;
    expectation = {
      mode = "dark";
      background = "#000000";
      accent = "#0000ff";
    };
  }
  {
    name = "the exception at the editor zed wins over the mode and the palette";
    outcome = theme_summary theme_exception_outcome;
    expectation = {
      mode = "light";
      background = "#000000";
      accent = "#102030";
    };
  }
  {
    name = "every assistant with an agent server is an agent server of zed";
    outcome = outcome_source settings_path server_outcome;
    expectation = expected_source [ ] {
      agent_servers.coding_assistant = {
        type = "custom";
        command = "/bin/agent";
        args = [ "--stdio" ];
        env.AGENT_HOME = "/home/alice/.agent";
      };
    };
  }
  {
    name = "an assistant without an agent server adds no agent server to zed";
    outcome = settings_document serverless_outcome ? agent_servers;
    expectation = false;
  }
  {
    name = "a machine with zed, claude_code and catppuccin assembles without errors";
    outcome = map cymenixos.error.description applications_instance.errors;
    expectation = [ ];
  }
  {
    name = "the package of zed is a derivation, never a text";
    outcome = settings_errors { package = "zed-editor"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "zed refuses a font of its own, since the exception lives at the editor";
    outcome = settings_errors { fonts.monospace.size = 16; };
    expectation = [ "field_excess" ];
  }
]
