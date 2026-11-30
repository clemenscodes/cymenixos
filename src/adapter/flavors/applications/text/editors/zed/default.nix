{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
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
    television
    writeText
    ;
  inherit (lib)
    const
    filterAttrs
    genAttrs
    makeBinPath
    mapAttrs
    optional
    optionalAttrs
    recursiveUpdate
    ;
  inherit (core.module_system.collection) default_interface;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core.process) invocation;
  inherit (core.concern) binding;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.development) assistants;
  inherit (ports.flavors.applications.development.version_control) clients;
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
    assistant_collection:
    let
      interfaces = assistant_collection.interfaces or { };
      server_interfaces = filterAttrs server_presence interfaces;
    in
    mapAttrs server_settings server_interfaces;
  configuration_file = core.generation.directory_file configuration_directory;
  difference_files = [
    "original"
    "revision"
  ];
  theme_modes = {
    dark_mode = "dark";
    light_mode = "light";
  };
  palette_settings =
    theme:
    let
      inherit (theme) palette;
      inherit (palette) states;
    in
    {
      theme = {
        mode = theme_modes.${theme.mode};
        dark = "One Dark";
        light = "One Light";
      };
      "experimental.theme_overrides" = {
        background = palette.background;
        "editor.background" = palette.background;
        "editor.foreground" = palette.foreground;
        "editor.active_line.background" = palette.selection;
        text = palette.foreground;
        "text.muted" = palette.subtext;
        "text.accent" = palette.accent;
        border = palette.border;
        "element.selected" = palette.selection;
        "panel.background" = palette.shadow;
        "status_bar.background" = palette.shadow;
        "title_bar.background" = palette.shadow;
        "tab_bar.background" = palette.shadow;
        error = states.error;
        success = states.success;
        warning = states.warning;
      };
    };
in
adapter {
  port = ports.flavors.applications.text.editors;
  name = "zed";
  receivers = [ preferences ];
  dependencies = {
    clients = type.option (type.collection clients);
    assistants = type.option (type.collection assistants);
  };
  settings = structure "zed" {
    package = field type.derivation { default = packages.zed-editor; };
    extensions = field (type.list type.text) { default = default_extensions; };
    path_programs = field (type.list type.derivation) {
      default = [
        nil
        nixd
        television
      ];
    };
  };
  implementation =
    {
      node,
      settings,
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
      font_exceptions = node.appearance.fonts;
      monospace_font = binding {
        interface = dependencies.monospace;
        exception = font_exceptions.monospace;
      };
      text_font = binding {
        interface = dependencies.text;
        exception = font_exceptions.text;
      };
      font_errors =
        name:
        core.concern.errors {
          interface = dependencies.${name};
          exception = font_exceptions.${name};
          path = [
            "appearance"
            "fonts"
            name
          ];
          key = ports.flavors.appearance.fonts.${name}.key;
        };
      monospace_part = monospace_settings monospace_font;
      text_part = text_settings text_font;
      font_settings = monospace_part // text_part;
      bound_theme = binding {
        interface = dependencies.theme;
        exception = node.appearance.theme;
      };
      bound_theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
      theme_settings = optionalAttrs (bound_theme != null) (
        palette_settings bound_theme
      );
      extension_flags = genAttrs extensions (const true);
      extension_settings.auto_install_extensions = extension_flags;
      servers = agent_servers dependencies.assistants;
      server_part = optionalAttrs (servers != { }) { agent_servers = servers; };
      adapter_settings =
        font_settings // extension_settings // theme_settings // server_part;
      user_settings = recursiveUpdate foreign_settings adapter_settings;
      client = default_interface dependencies.clients "default_client";
      client_command = client.command or "";
      tasks = fromJSON task_template ++ client_tasks client;
      placeholders = [
        "@editor@"
        "@television@"
        "@client@"
      ];
      replacements = [
        program
        "${television}/bin/tv"
        client_command
      ];
      task_text = replaceStrings placeholders replacements (toJSON tasks);
      settings_file = writeText "settings.json" (toJSON user_settings);
      tasks_file = writeText "tasks.json" task_text;
    in
    {
      errors = bound_theme_errors ++ font_errors "monospace" ++ font_errors "text";
      interface = {
        application = {
          inherit command;
          desktop_entry = "dev.zed.Zed.desktop";
          media_types = [ ];
        };
        surface = "window";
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
      contributions = [
        (contribution preferences {
          programs = [
            editor_package
            television
          ];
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
        })
      ];
    };
}
