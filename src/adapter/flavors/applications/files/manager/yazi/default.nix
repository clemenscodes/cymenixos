{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    readFile
    replaceStrings
    ;
  inherit (packages)
    eza
    exiftool
    fd
    ffmpegthumbnailer
    file
    fzf
    glow
    gnused
    hexyl
    jq
    lib
    mediainfo
    poppler
    ripgrep
    rsync
    substitute
    unar
    wl-clipboard
    writeShellApplication
    writeText
    xdg-desktop-portal-termfilechooser
    yaziPlugins
    zoxide
    ;
  inherit (lib)
    concatStrings
    getExe
    optional
    optionals
    ;
  inherit (core.module_system.collection) default_interface;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  inherit (ports.flavors.applications)
    development
    images
    media
    terminal
    text
    ;
  inherit (development.version_control) clients;
  configuration_directory = ".config/yazi";
  plugin_names = [
    "full-border"
    "git"
    "mediainfo"
    "piper"
    "rsync"
    "smart-enter"
    "toggle-pane"
  ];
  helper_programs = [
    file
    ffmpegthumbnailer
    unar
    poppler
    jq
    fd
    ripgrep
    fzf
    zoxide
    wl-clipboard
    exiftool
    mediainfo
    glow
    hexyl
    eza
    rsync
  ];
  configuration_file = core.generation.directory_file configuration_directory;
  foreign_text = name: readFile (./foreign_code + "/${name}");
  plugin_file =
    plugin_name:
    let
      source = "${yaziPlugins.${plugin_name}}";
    in
    configuration_file "plugins/${plugin_name}.yazi" source;
  plugin_files = map plugin_file plugin_names;
  palette_template = foreign_text "palette.toml";
  explorer_program = writeShellApplication {
    name = "y";
    bashOptions = [ ];
    excludeShellChecks = [
      "SC2155"
      "SC2164"
    ];
    text = foreign_text "y.sh";
  };
  role_text =
    name: placeholder: application:
    replaceStrings [ placeholder ] [ application.command ] (foreign_text name);
  role_fragments =
    name: placeholder: application:
    optional (application != null) (role_text name placeholder application);
  client_plugin = {
    name = "version-control";
    plugin = yaziPlugins.lazygit;
    upstream_call = "\"lazygit\",";
    call = interface: "\"${interface.command}\",";
  };
  argument_call = argument: ":arg(\"${argument.text}\")";
  prompt_call =
    interface:
    let
      inherit (interface.rendering) program arguments;
      argument_calls = map argument_call arguments;
    in
    concatStrings ([ "Command(\"${program}\")" ] ++ argument_calls);
  prompt_plugin = {
    name = "prompt";
    plugin = yaziPlugins.starship;
    upstream_call = "Command(\"starship\")\n                :arg(\"prompt\")";
    call = prompt_call;
  };
  role_plugin_files =
    role_plugin: application:
    let
      inherit (role_plugin) plugin call upstream_call;
      directory = "plugins/${role_plugin.name}.yazi";
      main_program = substitute {
        src = "${plugin}/main.lua";
        substitutions = [
          "--replace-fail"
          upstream_call
          (call application)
        ];
      };
    in
    optionals (application != null) [
      (configuration_file "${directory}/main.lua" "${main_program}")
      (configuration_file "${directory}/LICENSE" "${plugin}/LICENSE")
    ];
  file_chooser_path = ".config/xdg-desktop-portal-termfilechooser/config";
  file_chooser_portal = xdg-desktop-portal-termfilechooser;
  file_chooser_entry =
    package: application:
    let
      wrapper = writeShellApplication {
        name = "yazi-termfilechooser-wrapper";
        runtimeInputs = [
          package
          gnused
        ];
        text = role_text "termfilechooser_wrapper.sh" "@terminal@" application;
      };
      configuration_text = replaceStrings [ "@wrapper@" ] [ (getExe wrapper) ] (
        foreign_text "termfilechooser.conf"
      );
      configuration = writeText "config" configuration_text;
    in
    {
      path = file_chooser_path;
      source = "${configuration}";
    };
in
adapter {
  port = ports.flavors.applications.files.manager;
  name = "yazi";
  receivers = [
    preferences
    shell
  ];
  dependencies = {
    player = type.option (type.adapter media.player);
    viewer = type.option (type.adapter images.viewer);
    highlighter = type.option (type.adapter text.viewer);
    terminal = type.option (type.adapter terminal);
    prompt = type.option (type.adapter shell.prompt);
    clients = type.option (type.collection clients);
  };
  settings = structure "yazi" {
    package = structure.field type.derivation { default = packages.yazi; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) package;
      inherit (dependencies)
        player
        viewer
        highlighter
        prompt
        ;
      client = default_interface dependencies.clients "default_client";
      theme = core.concern.binding {
        interface = dependencies.theme;
        exception = node.appearance.theme;
      };
      theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
      theme_text = core.appearance.palette_text theme.palette palette_template;
      theme_files = optional (theme != null) (
        configuration_file "theme.toml" "${writeText "theme.toml" theme_text}"
      );
      fragments =
        role_fragments "video_opener.toml" "@player@" player
        ++ role_fragments "image_opener.toml" "@viewer@" viewer
        ++ role_fragments "table_previewer.toml" "@highlighter@" highlighter;
      configuration_texts = [ (foreign_text "yazi.toml") ] ++ fragments;
      configuration = writeText "yazi.toml" (concatStrings configuration_texts);
      binding_texts = [
        (foreign_text "keymap.toml")
      ]
      ++ role_fragments "client_binding.toml" "@client@" client;
      bindings = writeText "keymap.toml" (concatStrings binding_texts);
      prompt_presence = prompt != null;
      prompt_setup = foreign_text "prompt_setup.lua";
      prompt_setups = optional prompt_presence prompt_setup;
      initialization_texts = [ (foreign_text "init.lua") ] ++ prompt_setups;
      initialization_text = concatStrings initialization_texts;
      initialization = writeText "init.lua" initialization_text;
      role_plugins =
        role_plugin_files client_plugin client
        ++ role_plugin_files prompt_plugin prompt;
      terminal_presence = dependencies.terminal != null;
      file_chooser_files = optional terminal_presence (
        file_chooser_entry package dependencies.terminal
      );
      file_chooser_programs = optional terminal_presence file_chooser_portal;
    in
    {
      errors = theme_errors;
      interface = {
        command = "y";
        desktop_entry = "yazi.desktop";
        media_types = [ ];
      };
      contributions = [
        (contribution preferences {
          programs = [
            package
            explorer_program
          ]
          ++ helper_programs
          ++ file_chooser_programs;
          files = [
            (configuration_file "yazi.toml" "${configuration}")
            (configuration_file "keymap.toml" "${bindings}")
            (configuration_file "init.lua" "${initialization}")
          ]
          ++ file_chooser_files
          ++ plugin_files
          ++ role_plugins
          ++ theme_files;
        })
        (contribution shell {
          initialization.body.zsh = foreign_text "initialization.zsh";
        })
      ];
    };
}
