{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos)
    filling
    packages
    type
    ;
  inherit (builtins)
    filter
    fromJSON
    length
    readFile
    replaceStrings
    toJSON
    ;
  inherit (packages) lib writeText;
  inherit (lib) const genAttrs recursiveUpdate;
  inherit (cymenixos.process) argument;
  inherit (cymenixos.appearance) palette_text;
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    session_variables
    ;
  adapter = cymenixos.tree.nodes."flavors/applications/text/editors".adapters.zed;
  applications.text.editors = {
    adapter = [ "zed" ];
    default_editor = "zed";
  };
  key = "text.editors.adapters.zed";
  default_editor = instance { inherit applications key; };
  inherit (default_editor) interface;
  homes = default_editor.realization.home;
  persistence = cymenixos.linux.field_values [
    "persistence"
    "directories"
  ] homes;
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
  stated_settings =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  implementation_outcome =
    node: settings: dependencies:
    adapter.implementation {
      inherit node settings;
      entries.adapter = "zed";
      dependencies = {
        fonts = {
          monospace = null;
          text = null;
        };
        theme = null;
        region = null;
        keyboard = null;
        selection = { };
        clients = { };
        assistants = { };
      }
      // dependencies;
    };
  node_outcome = node: implementation_outcome node filled_settings;
  direct_outcome = node_outcome default_node;
  outcome_source =
    path: outcome: file_source path outcome.interface.realization.home;
  settings_path = ".config/zed/settings.json";
  tasks_path = ".config/zed/tasks.json";
  default_outcome = direct_outcome { };
  settings_source = outcome_source settings_path;
  tasks_source = outcome_source tasks_path;
  font_settings = font_size: {
    buffer_font_family = "Lilex";
    buffer_font_size = font_size;
    terminal.font_family = "Lilex";
    ui_font_family = "Lilex";
    ui_font_size = font_size;
    agent_ui_font_size = font_size;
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
    clients.lazygit = {
      application.command = "lazygit";
      default = true;
    };
  };
  pickers = {
    files = "/bin/files";
    lines = "/bin/lines";
  };
  selection_outcome = direct_outcome {
    selection.television = {
      inherit pickers;
      default_selector = true;
    };
  };
  lineless_outcome = direct_outcome {
    selection.television = {
      pickers = pickers // {
        lines = null;
      };
      default_selector = true;
    };
  };
  file_finder_presence = task: task.label == "file_finder";
  file_tasks = filter file_finder_presence base_tasks;
  vim_outcome = direct_outcome { keyboard.bindings.style = "vim_style"; };
  keyboard_node_outcome =
    input:
    implementation_outcome default_node (stated_settings { inherit input; }) {
      keyboard.bindings.style = "vim_style";
    };
  standard_vim_outcome = keyboard_node_outcome {
    keyboard.bindings.style = "standard_style";
  };
  declined_vim_outcome = keyboard_node_outcome { keyboard = null; };
  foreign_settings = fromJSON (readFile ../foreign_code/settings.json);
  extension_flags =
    extensions: genAttrs (filled_settings.extensions ++ extensions) (const true);
  expected_source =
    extensions: settings:
    let
      extension_settings.auto_install_extensions = extension_flags extensions;
      adapter_settings = extension_settings // { autosave = "off"; } // settings;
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
  theme_template = readFile ../foreign_code/theme.json;
  text_adapter = import ../. {
    cymenixos = cymenixos // {
      packages = packages // {
        writeText = _: text: text;
      };
    };
  };
  region = hour_cycle: {
    clock = {
      inherit hour_cycle;
      patterns = {
        date = null;
        time = null;
      };
    };
  };
  hour_format =
    settings_value: dependencies:
    let
      outcome = text_adapter.implementation {
        node = default_node;
        settings = stated_settings settings_value;
        entries.adapter = "zed";
        dependencies = {
          fonts = {
            monospace = null;
            text = null;
          };
          theme = null;
          region = null;
          keyboard = null;
          selection = { };
          clients = { };
          assistants = { };
        }
        // dependencies;
      };
      document = fromJSON (settings_source outcome);
    in
    document.hour_format or null;
  theme_settings =
    theme_mode: palette:
    let
      mode_template = replaceStrings [ "@theme_mode@" ] [ theme_mode ] theme_template;
    in
    fromJSON (palette_text palette mode_template);
  exception_palette = night_theme.palette // {
    accent = "#102030";
  };
  task_template = readFile ../foreign_code/tasks.json;
  client_task_template = readFile ../foreign_code/version_control_task.json;
  base_tasks = fromJSON task_template;
  client_tasks = [ (fromJSON client_task_template) ];
  tasks_file =
    outcome: client_command: tasks:
    let
      editor_program = outcome.interface.comparison.difference.invocation.program;
      placeholders = [
        "@editor@"
        "@files@"
        "@lines@"
        "@client@"
      ];
      stated_pickers = if tasks == base_tasks then pickers else { };
      replacements = [
        editor_program
        (stated_pickers.files or "")
        (stated_pickers.lines or "")
        client_command
      ];
      task_text = replaceStrings placeholders replacements (toJSON tasks);
    in
    "${writeText "tasks.json" task_text}";
  agent_server = {
    program = "/bin/agent";
    arguments = [ (argument.text "--stdio") ];
    environment.AGENT_HOME = "/home/alice/.agent";
  };
  serverless_assistant.agent_server = null;
  server_outcome = direct_outcome {
    assistants = {
      coding_assistant = { inherit agent_server; };
      inherit serverless_assistant;
    };
  };
  serverless_outcome = direct_outcome {
    assistants = { inherit serverless_assistant; };
  };
  applications_instance = instance {
    applications = applications // {
      development.assistants.adapter = [ "claude_code" ];
    };
    flavor.appearance.theme.adapter = "catppuccin";
    inherit key;
  };
  behaviour = {
    editing = {
      formatting.saving = true;
      saving = {
        trigger = "delay";
        delay.milliseconds = 500;
      };
    };
    layout = {
      minimap = false;
      scroll_bars = false;
    };
    terminal = {
      scrollback.lines = 50000;
      selection.copying_automation = true;
    };
    trust.worktrees = true;
  };
  behaviour_outcome = adapter.implementation {
    node = default_node;
    settings = filling {
      type = adapter.settings;
      value = behaviour;
    };
    entries.adapter = "zed";
    dependencies = {
      fonts = {
        monospace = font;
        text = null;
      };
      theme = null;
      region = null;
      keyboard = null;
      selection = { };
      clients = { };
      assistants = { };
    };
  };
  behaviour_settings = {
    format_on_save = "on";
    autosave.after_delay.milliseconds = 500;
    minimap.show = "never";
    scrollbar.axes = {
      horizontal = false;
      vertical = false;
    };
    terminal = {
      max_scroll_history_lines = 50000;
      copy_on_select = true;
      font_family = "Lilex";
    };
    session.trust_all_worktrees = true;
    buffer_font_family = "Lilex";
    buffer_font_size = 12;
  };
  delay_outcome = adapter.implementation {
    node = default_node;
    settings = filling {
      type = adapter.settings;
      value.editing.saving.trigger = "delay";
    };
    entries.adapter = "zed";
    dependencies = {
      fonts = {
        monospace = null;
        text = null;
      };
      theme = null;
      region = null;
      keyboard = null;
      selection = { };
      clients = { };
      assistants = { };
    };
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
    name = "zed writes its settings, its keys, its tasks and its debugger in the home";
    outcome = entry_paths "files" homes;
    expectation = [
      ".config/zed/settings.json"
      ".config/zed/keymap.json"
      ".config/zed/tasks.json"
      ".config/zed/debug.json"
    ];
  }
  {
    name = "zed installs its program for its user";
    outcome = program_names homes;
    expectation = [ "zed-editor" ];
  }
  {
    name = "zed as the default editor states zeditor in EDITOR";
    outcome = session_variables homes;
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
    outcome = session_variables default_outcome.interface.realization.home;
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
    name = "zed offers Linux its desktop entry";
    outcome = default_editor.realization.applications;
    expectation = [
      {
        command = "zeditor";
        desktop_entry = "dev.zed.Zed.desktop";
        window_class = null;
      }
    ];
  }
  {
    name = "zed installs twenty-eight extensions and finds two packages on its path";
    outcome = {
      extensions = length filled_settings.extensions;
      path_programs = map program_name filled_settings.path_programs;
    };
    expectation = {
      extensions = 28;
      path_programs = [
        "nil"
        "nixd"
      ];
    };
  }
  {
    name = "zed states no font without the fonts of the appearance";
    outcome = settings_source default_outcome;
    expectation = expected_source [ ] { };
  }
  {
    name = "the fonts of the appearance are the fonts of zed with their sizes";
    outcome = settings_source large_font_outcome;
    expectation = expected_source [ ] (font_settings 20);
  }
  {
    name = "a size stated at the editor zed wins over the size of the appearance";
    outcome = settings_source exception_large_font_outcome;
    expectation = expected_source [ ] (font_settings 16);
  }
  {
    name = "a default client of version control adds its task to zed";
    outcome = {
      default_tasks = tasks_source default_outcome;
      client_tasks = tasks_source client_outcome;
    };
    expectation = {
      default_tasks = tasks_file default_outcome "" [ ];
      client_tasks = tasks_file client_outcome "lazygit" client_tasks;
    };
  }
  {
    name = "a selection without a picker of lines leaves out the tasks that find a text";
    outcome = tasks_source lineless_outcome;
    expectation = "${writeText "tasks.json" (
      replaceStrings
        [ "@editor@" "@files@" ]
        [
          lineless_outcome.interface.comparison.difference.invocation.program
          pickers.files
        ]
        (toJSON file_tasks)
    )}";
  }
  {
    name = "the pickers of the default selection find files and lines from zed";
    outcome = tasks_source selection_outcome;
    expectation = tasks_file selection_outcome "" base_tasks;
  }
  {
    name = "zed moves with the keys of vim where the keyboard states their style";
    outcome = settings_source vim_outcome;
    expectation = expected_source [ ] { vim_mode = true; };
  }
  {
    name = "a stated style of the keys of zed wins over the keyboard";
    outcome = settings_source standard_vim_outcome;
    expectation = expected_source [ ] { vim_mode = false; };
  }
  {
    name = "zed retains its own keys where its settings decline the keyboard";
    outcome = settings_source declined_vim_outcome;
    expectation = expected_source [ ] { };
  }
  {
    name = "the declared editing, layout, terminal and trust reach the settings of zed";
    outcome = settings_source behaviour_outcome;
    expectation = expected_source [ ] behaviour_settings;
  }
  {
    name = "zed leaves editing, layout, terminal and trust to Zed by default";
    outcome = {
      inherit (filled_settings)
        editing
        layout
        terminal
        trust
        ;
    };
    expectation = {
      editing = {
        formatting.saving = null;
        saving = {
          trigger = null;
          delay = null;
        };
      };
      layout = {
        minimap = null;
        scroll_bars = null;
      };
      terminal = {
        scrollback.lines = null;
        selection.copying_automation = null;
      };
      trust.worktrees = null;
    };
  }
  {
    name = "the trigger delay without a duration is an error of the delay";
    outcome = map (stated_error: {
      inherit (stated_error) variant path;
    }) delay_outcome.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "editing"
          "saving"
          "delay"
        ];
      }
    ];
  }
  {
    name = "the label of the task of version control names no client";
    outcome = (fromJSON client_task_template).label;
    expectation = "version control";
  }
  {
    name = "zed states no theme of its own without a theme";
    outcome = settings_source default_outcome;
    expectation = expected_source [ ] { };
  }
  {
    name = "the mode and the palette of the theme are the theme of zed";
    outcome = settings_source theme_outcome;
    expectation = expected_source [ ] (theme_settings "dark" night_theme.palette);
  }
  {
    name = "the exception at the editor zed wins over the mode and the palette";
    outcome = settings_source theme_exception_outcome;
    expectation = expected_source [ ] (theme_settings "light" exception_palette);
  }
  {
    name = "an exception that declines the theme retains zed without a theme of its own";
    outcome = settings_source (
      node_outcome (port_node { appearance.theme = null; }) {
        theme = night_theme;
      }
    );
    expectation = expected_source [ ] { };
  }
  {
    name = "every assistant with an agent server is an agent server of zed";
    outcome = settings_source server_outcome;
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
    outcome = settings_source serverless_outcome;
    expectation = expected_source [ ] { };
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
  {
    name = "zed opens a file at a line by its path and its line";
    outcome = map (argument: argument.text) interface.position.invocation.arguments;
    expectation = [ "@file@:@line@" ];
  }
  {
    name = "the icons of zed follow the mode of the theme";
    outcome =
      map (theme_mode: (theme_settings theme_mode night_theme.palette).icon_theme)
        [
          "dark"
          "light"
        ];
    expectation = [
      {
        mode = "dark";
        dark = "VSCode Icons for Zed (Dark)";
        light = "VSCode Icons for Zed (Light)";
      }
      {
        mode = "light";
        dark = "VSCode Icons for Zed (Dark)";
        light = "VSCode Icons for Zed (Light)";
      }
    ];
  }
  {
    name = "the hour cycle of the region is the clock of zed";
    outcome = map (hour_cycle: hour_format { } { region = region hour_cycle; }) [
      "twelve_hour_cycle"
      "twenty_four_hour_cycle"
      null
    ];
    expectation = [
      "hour12"
      "hour24"
      null
    ];
  }
  {
    name = "the exception of the region of zed wins over the region";
    outcome =
      map (value: hour_format value { region = region "twelve_hour_cycle"; })
        [
          { region.clock.hour_cycle = "twenty_four_hour_cycle"; }
          { region = null; }
        ];
    expectation = [
      "hour24"
      null
    ];
  }
  {
    name = "without a region zed retains its own clock";
    outcome = hour_format { } { };
    expectation = null;
  }
]
