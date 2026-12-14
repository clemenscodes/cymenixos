{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    attrNames
    filter
    fromJSON
    readFile
    replaceStrings
    toJSON
    ;
  inherit (packages)
    lib
    makeWrapper
    nil
    nixd
    symlinkJoin
    writeText
    ;
  inherit (lib)
    mapNullable
    const
    filterAttrs
    genAttrs
    hasInfix
    makeBinPath
    mapAttrs
    optional
    optionalAttrs
    optionals
    recursiveUpdate
    ;
  inherit (cymenixos.selection) default_interface designated_interface;
  inherit (structure) field option_field;
  inherit (cymenixos.process.structures) duration;
  inherit (cymenixos.process) invocation;
  inherit (ports.flavors.applications.development) assistants;
  inherit (ports.flavors.applications.development.version_control) clients;
  inherit (ports.flavors) appearance;
  default_variables = cymenixos.linux.applications.default_variables {
    inherit packages;
  };
  command = "zeditor";
  configuration_directory = ".config/zed";
  default_extensions = [
    "nix"
    "basher"
    "toml"
    "json5"
    "git-firefly"
    "github-actions"
    "angular"
    "crates-lsp"
    "vscode-icons"
    "dockerfile"
    "csv"
    "env"
    "log"
    "lua"
    "latex"
    "html"
    "helm"
    "docker-compose"
    "nginx"
    "markdown-oxide"
    "terraform"
    "prisma"
    "sql"
    "make"
    "scss"
    "ini"
    "neocmake"
    "color-highlight"
  ];
  foreign_settings = fromJSON (readFile ./foreign_code/settings.json);
  task_template = readFile ./foreign_code/tasks.json;
  client_task_template = readFile ./foreign_code/version_control_task.json;
  monospace_settings =
    font:
    optionalAttrs (font != null) {
      buffer_font_family = font.family;
      buffer_font_size = font.size;
      terminal.font_family = font.family;
    };
  text_settings =
    font:
    optionalAttrs (font != null) {
      ui_font_family = font.family;
      ui_font_size = font.size;
      agent_ui_font_size = font.size;
    };
  client_tasks =
    client: optional (client != null) (fromJSON client_task_template);
  argument_text = argument: argument.text;
  server_presence = _: assistant: assistant.agent_server != null;
  server_settings = _: assistant: {
    type = "custom";
    command = assistant.agent_server.program;
    args = map argument_text assistant.agent_server.arguments;
    env = assistant.agent_server.environment;
  };
  agent_servers =
    interfaces:
    let
      server_interfaces = filterAttrs server_presence interfaces;
    in
    mapAttrs server_settings server_interfaces;
  configuration_file = cymenixos.generation.directory_file configuration_directory;
  difference_files = [
    "original"
    "revision"
  ];
  binding_style =
    keyboard: if keyboard == null then null else keyboard.bindings.style;
  vim_values = {
    vim_style = true;
    standard_style = false;
  };
  input_settings =
    style: optionalAttrs (style != null) { vim_mode = vim_values.${style}; };
  picker_tasks =
    selection:
    let
      line_presence = selection.pickers.lines != null;
      task_presence = task: line_presence || !(hasInfix "@lines@" task.command);
    in
    optionals (selection != null) (filter task_presence (fromJSON task_template));
  theme_modes = {
    dark_mode = "dark";
    light_mode = "light";
  };
  theme_template = readFile ./foreign_code/theme.json;
  hour_formats = {
    twelve_hour_cycle = "hour12";
    twenty_four_hour_cycle = "hour24";
  };
  clock_settings =
    region:
    optionalAttrs (region != null && region.clock.hour_cycle != null) {
      hour_format = hour_formats.${region.clock.hour_cycle};
    };
  saving_values = {
    focus_change = "on_focus_change";
    window_change = "on_window_change";
  };
  saving_triggers = [ "delay" ] ++ attrNames saving_values;
  formatting_value = save: if save then "on" else "off";
  minimap_value = minimap: if minimap then "always" else "never";
  formatting = structure "zed formatting" {
    saving = option_field type.boolean;
  };
  saving = structure "zed saving" {
    trigger = option_field (type.enumeration saving_triggers);
    delay = option_field duration;
  };
  editing = structure "zed editing" {
    formatting = field formatting { default = { }; };
    saving = field saving { default = { }; };
  };
  layout = structure "zed layout" {
    minimap = option_field type.boolean;
    scroll_bars = option_field type.boolean;
  };
  scrollback = structure "zed scrollback" {
    lines = option_field type.integer;
  };
  selection = structure "zed terminal selection" {
    copying_automation = option_field type.boolean;
  };
  terminal_structure = structure "zed terminal" {
    scrollback = field scrollback { default = { }; };
    selection = field selection { default = { }; };
  };
  trust = structure "zed trust" {
    worktrees = option_field type.boolean;
  };
  value_presence = _: value: value != null;
  present_settings = filterAttrs value_presence;
  section_presence = _: section: section != { };
  present_sections = filterAttrs section_presence;
  delay_absence =
    saving_settings:
    saving_settings.trigger == "delay" && saving_settings.delay == null;
  delay_error = error.mismatch.type {
    path = [
      "editing"
      "saving"
      "delay"
    ];
    expectation = "a duration, which the trigger delay requires";
    finding = "no duration";
  };
  saving_value =
    saving_settings:
    if delay_absence saving_settings then
      null
    else if saving_settings.trigger == "delay" then
      { after_delay.milliseconds = saving_settings.delay.milliseconds; }
    else if saving_settings.trigger == null then
      "off"
    else
      saving_values.${saving_settings.trigger};
  scroll_bar_axes =
    visibility:
    present_settings {
      horizontal = visibility;
      vertical = visibility;
    };
  behaviour_settings =
    settings:
    let
      inherit (settings) editing layout trust;
      inherit (settings.terminal) scrollback selection;
      terminal_settings = present_settings {
        max_scroll_history_lines = scrollback.lines;
        copy_on_select = selection.copying_automation;
      };
      minimap_settings = present_settings {
        show = mapNullable minimap_value layout.minimap;
      };
      scroll_bar_settings = present_sections {
        axes = scroll_bar_axes layout.scroll_bars;
      };
      session_settings = present_settings {
        trust_all_worktrees = trust.worktrees;
      };
      value_settings = present_settings {
        format_on_save = mapNullable formatting_value editing.formatting.saving;
        autosave = saving_value editing.saving;
      };
      section_settings = present_sections {
        terminal = terminal_settings;
        minimap = minimap_settings;
        scrollbar = scroll_bar_settings;
        session = session_settings;
      };
    in
    value_settings // section_settings;
  palette_settings =
    theme:
    let
      theme_mode = theme_modes.${theme.mode};
      palette_template =
        replaceStrings [ "@theme_mode@" ] [ theme_mode ]
          theme_template;
    in
    fromJSON (cymenixos.appearance.palette_text theme.palette palette_template);
in
adapter {
  port = ports.flavors.applications.text.editors;
  name = "zed";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    clients = type.map (type.adapter clients);
    assistants = type.map (type.adapter assistants);
    fonts = {
      monospace = type.option (type.adapter appearance.fonts.monospace);
      text = type.option (type.adapter appearance.fonts.text);
    };
    region = type.option (type.adapter ports.flavors.region);
    keyboard = type.option (type.adapter ports.flavors.input.keyboard);
    selection = type.map (type.adapter ports.flavors.session.shell.selection);
  };
  settings = structure "zed" {
    input = field cymenixos.input.structures.exception { default = { }; };
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
    package = field type.derivation { default = packages.zed-editor; };
    extensions = field (type.list type.text) { default = default_extensions; };
    path_programs = field (type.list type.derivation) {
      default = [
        nil
        nixd
      ];
    };
    editing = field editing { default = { }; };
    layout = field layout { default = { }; };
    terminal = field terminal_structure { default = { }; };
    trust = field trust { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      entries,
      dependencies,
      ...
    }:
    let
      inherit (settings) package extensions path_programs;
      program_path = makeBinPath path_programs;
      editor_package = symlinkJoin {
        inherit (package) name;
        paths = [ package ];
        nativeBuildInputs = [ makeWrapper ];
        postBuild = ''
          wrapProgram "$out/bin/${command}" --suffix PATH : "${program_path}"
        '';
      };
      program = "${editor_package}/bin/${command}";
      font_concern =
        name:
        cymenixos.concern {
          port = ports.flavors.appearance.fonts.${name};
          interface = dependencies.fonts.${name};
          exception = node.appearance.fonts.${name};
          path = [
            "appearance"
            "fonts"
            name
          ];
        };
      monospace_concern = font_concern "monospace";
      text_concern = font_concern "text";
      monospace_font = monospace_concern.value;
      text_font = text_concern.value;
      monospace_part = monospace_settings monospace_font;
      text_part = text_settings text_font;
      font_settings = monospace_part // text_part;
      bound_theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      bound_theme = bound_theme_concern.value;
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = settings.region;
        path = [ "region" ];
      };
      region_settings = clock_settings region_concern.value;
      keyboard_concern = cymenixos.concern {
        port = ports.flavors.input.keyboard;
        interface = dependencies.keyboard;
        exception = settings.input.keyboard;
        path = [
          "input"
          "keyboard"
        ];
      };
      style = binding_style keyboard_concern.value;
      theme_settings = optionalAttrs (bound_theme != null) (
        palette_settings bound_theme
      );
      extension_flags = genAttrs extensions (const true);
      extension_settings.auto_install_extensions = extension_flags;
      servers = agent_servers dependencies.assistants;
      server_part = optionalAttrs (servers != { }) { agent_servers = servers; };
      environment_settings =
        font_settings
        // extension_settings
        // theme_settings
        // server_part
        // region_settings
        // input_settings style;
      behaviour_part = behaviour_settings settings;
      adapter_settings = recursiveUpdate behaviour_part environment_settings;
      user_settings = recursiveUpdate foreign_settings adapter_settings;
      client = default_interface dependencies.clients;
      client_command = client.application.command or "";
      selection = designated_interface "default_selector" dependencies.selection;
      tasks = picker_tasks selection ++ client_tasks client;
      line_picker = selection.pickers.lines or null;
      line_text = if line_picker == null then "" else line_picker;
      placeholders = [
        "@editor@"
        "@files@"
        "@lines@"
        "@client@"
      ];
      replacements = [
        program
        (selection.pickers.files or "")
        line_text
        client_command
      ];
      task_text = replaceStrings placeholders replacements (toJSON tasks);
      settings_file = writeText "settings.json" (toJSON user_settings);
      tasks_file = writeText "tasks.json" task_text;
      default_presence = node.default_editor == entries.adapter;
      delay_errors = optional (delay_absence settings.editing.saving) delay_error;
      variables = default_variables {
        variable_name = "EDITOR";
        default = default_presence;
        inherit command;
      };
    in
    {
      errors =
        bound_theme_concern.errors
        ++ region_concern.errors
        ++ monospace_concern.errors
        ++ text_concern.errors
        ++ keyboard_concern.errors
        ++ delay_errors;
      interface = {
        default_selection = default_presence;
        application = {
          inherit command;
          media_types = [ ];
        };
        surface = "window";
        position.invocation = invocation program [ "@file@:@line@" ];
        comparison = {
          difference = {
            invocation = invocation program [
              "--wait"
              "--diff"
            ];
            files = difference_files;
          };
          merge = null;
        };
      };
      interface.realization = {
        applications = {
          inherit command;
          desktop_entry = "dev.zed.Zed.desktop";
        };
        home = [
          {
            programs = [ editor_package ];
            session = { inherit variables; };
            files = [
              (configuration_file "settings.json" "${settings_file}")
              (configuration_file "keymap.json" "${./foreign_code/keymap.json}")
              (configuration_file "tasks.json" "${tasks_file}")
              (configuration_file "debug.json" "${./foreign_code/debug.json}")
            ];
            persistence.directories = [
              ".local/share/zed"
              configuration_directory
            ];
          }
        ];
      };
    };
}
