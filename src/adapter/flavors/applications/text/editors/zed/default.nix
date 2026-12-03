{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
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
  inherit (cymenixos.collection) default_interface;
  inherit (structure) field;
  inherit (cymenixos.process) invocation;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.development) assistants;
  inherit (ports.flavors.applications.development.version_control) clients;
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
    assistant_collection:
    let
      interfaces = assistant_collection.interfaces or { };
      server_interfaces = filterAttrs server_presence interfaces;
    in
    mapAttrs server_settings server_interfaces;
  configuration_file = cymenixos.generation.directory_file configuration_directory;
  difference_files = [
    "original"
    "revision"
  ];
  theme_modes = {
    dark_mode = "dark";
    light_mode = "light";
  };
  theme_template = readFile ./foreign_code/theme.json;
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
      collection,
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
      client_command = client.application.command or "";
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
      variables = default_variables {
        placeholder = "editor";
        variable_name = "EDITOR";
        inherit collection entries command;
      };
    in
    {
      errors =
        bound_theme_concern.errors ++ monospace_concern.errors ++ text_concern.errors;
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
        })
      ];
    };
}
