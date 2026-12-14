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
    attrValues
    concatMap
    concatStringsSep
    dirOf
    hasAttr
    intersectAttrs
    mapAttrs
    readFile
    removeAttrs
    replaceStrings
    toJSON
    ;
  inherit (packages)
    _7zz
    chafa
    eza
    exiftool
    fd
    ffmpeg-headless
    ffmpegthumbnailer
    file
    glow
    hexyl
    imagemagick
    jq
    lib
    mediainfo
    poppler
    poppler-utils
    resvg
    rsync
    substitute
    unar
    wl-clipboard
    writeShellApplication
    writeText
    xdg-desktop-portal-termfilechooser
    yaziPlugins
    ;
  inherit (lib)
    boolToString
    concatStrings
    filterAttrs
    getExe
    optional
    optionalString
    optionals
    ;
  inherit (cymenixos.selection) default_interface;
  inherit (structure) field list_field option_field;
  inherit (cymenixos.process.structures) duration;
  inherit (ports.flavors.session) desktop shell;
  inherit (ports.flavors.applications)
    development
    documents
    images
    media
    terminal
    text
    ;
  inherit (development.version_control) clients;
  default_application =
    interfaces: (default_interface interfaces).application or null;
  binding = structure "yazi binding" {
    keys = field (type.list type.text) { };
    commands = field (type.list type.text) { };
    description = option_field type.text;
  };
  image_size = structure "yazi image size" {
    width = field type.integer { default = 600; };
    height = field type.integer { default = 900; };
  };
  image_preview = structure "yazi image preview" {
    delay = field duration { default.milliseconds = 30; };
    size = field image_size { default = { }; };
  };
  preview = structure "yazi preview" {
    image = field image_preview { default = { }; };
    table = field type.boolean { default = true; };
  };
  openers = structure "yazi openers" {
    editor = field type.boolean { default = true; };
    documents = field type.boolean { default = true; };
    videos = field type.boolean { default = true; };
    images = field type.boolean { default = true; };
  };
  plugins = structure "yazi plugins" {
    version_control = field type.boolean { default = true; };
    prompt = field type.boolean { default = true; };
  };
  glow_styles = {
    dark_mode = "dark";
    light_mode = "light";
  };
  erasure_binding = {
    keys = [ "d" ];
    commands = [ "shell --confirm 'rm -rf %s'" ];
    description = "Remove files instantly";
  };
  toml_list = values: "[${concatStringsSep ", " (map toJSON values)}]";
  binding_text =
    stated_binding:
    let
      inherit (stated_binding) description;
      description_line = optionalString (
        description != null
      ) "desc = ${toJSON description}\n";
    in
    "[[mgr.prepend_keymap]]\n"
    + description_line
    + "on = ${toml_list stated_binding.keys}\n"
    + "run = ${toml_list stated_binding.commands}\n\n";
  configuration_directory = ".config/yazi";
  command = "y";
  plugin_names = [
    "full-border"
    "git"
    "mediainfo"
    "piper"
    "rsync"
    "smart-enter"
    "toggle-pane"
  ];
  editor_surfaces = {
    terminal = "block = true";
    window = "orphan = true";
  };
  document_rule = media_type: ''

    [[open.prepend_rules]]
    mime = ${toJSON media_type}
    use = "document"
  '';
  helper_programs = [
    file
    ffmpegthumbnailer
    unar
    poppler
    jq
    fd
    exiftool
    mediainfo
    glow
    hexyl
    eza
    rsync
  ];
  runtime_dependencies = [
    jq
    poppler-utils
    _7zz
    ffmpeg-headless
    fd
    imagemagick
    chafa
    resvg
  ];
  program_directory = interface: dirOf (dirOf interface.program);
  tool_directories = interfaces: map program_directory (attrValues interfaces);
  tool_absence = _: interfaces: interfaces == { };
  tool_bindings = {
    selectors = {
      keys = [ "z" ];
      commands = [ "noop" ];
      description = null;
    };
    navigators = {
      keys = [ "Z" ];
      commands = [ "noop" ];
      description = null;
    };
    searchers = {
      keys = [ "S" ];
      commands = [ "noop" ];
      description = null;
    };
  };
  configuration_file = cymenixos.generation.directory_file configuration_directory;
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
  editor_text =
    editor:
    replaceStrings
      [
        "@editor@"
        "@surface@"
      ]
      [
        editor.application.command
        editor_surfaces.${editor.surface}
      ]
      (foreign_text "editor_opener.toml");
  editor_fragments = editor: optional (editor != null) (editor_text editor);
  document_text =
    application:
    concatStrings (map document_rule application.media_types)
    + role_text "document_opener.toml" "@viewer@" application;
  document_fragments =
    application: optional (application != null) (document_text application);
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
  file_chooser_backend = {
    package = xdg-desktop-portal-termfilechooser;
    name = "termfilechooser";
    interfaces = [ "org.freedesktop.impl.portal.FileChooser" ];
  };
  file_chooser_entry =
    package: application:
    let
      wrapper = writeShellApplication {
        name = "yazi-termfilechooser-wrapper";
        runtimeInputs = [ package ];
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
  realizations = [
    "applications"
    "home"
    "shell"
    "portals"
  ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    players = type.map (type.adapter media.player);
    viewers = type.map (type.adapter images.viewer);
    highlighters = type.map (type.adapter text.viewer);
    terminals = type.map (type.adapter terminal);
    editors = type.map (type.adapter text.editors);
    document_viewers = type.map (type.adapter documents.viewer);
    desktop = type.option (type.adapter desktop);
    prompt = type.option (type.adapter shell.prompt);
    clients = type.map (type.adapter clients);
    selectors = type.map (type.adapter shell.selection);
    navigators = type.map (type.adapter shell.navigation);
    searchers = type.map (type.adapter text.search);
  };
  settings = structure "yazi" {
    package = field type.derivation { default = packages.yazi; };
    bindings = list_field binding;
    preview = field preview { default = { }; };
    openers = field openers { default = { }; };
    plugins = field plugins { default = { }; };
    file_chooser = field type.boolean { default = true; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      inherit (settings) openers plugins;
      tools = {
        inherit (dependencies) selectors navigators searchers;
      };
      absent_tools = filterAttrs tool_absence tools;
      absent_bindings = attrValues (intersectAttrs absent_tools tool_bindings);
      package = settings.package.override {
        optionalDeps = runtime_dependencies;
        extraPackages = concatMap tool_directories (attrValues tools);
      };
      accepted_role = acceptance: value: if acceptance then value else null;
      prompt = accepted_role plugins.prompt dependencies.prompt;
      player = accepted_role openers.videos (
        default_application dependencies.players
      );
      viewer = accepted_role openers.images (
        default_application dependencies.viewers
      );
      highlighter = accepted_role settings.preview.table (
        default_application dependencies.highlighters
      );
      terminal = accepted_role settings.file_chooser (
        default_application dependencies.terminals
      );
      client = accepted_role plugins.version_control (
        default_application dependencies.clients
      );
      editor = accepted_role openers.editor (default_interface dependencies.editors);
      document_viewer = accepted_role openers.documents (
        default_application dependencies.document_viewers
      );
      clipboard_presence =
        dependencies.desktop == null
        || dependencies.desktop.display_protocol == "wayland";
      clipboard_programs = optional clipboard_presence wl-clipboard;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      inherit (node) shortcuts;
      directory_paths = dependencies.directories.paths or { };
      directory_presence = dependencies.directories != null;
      shortcut_presence = _: directory_name: hasAttr directory_name directory_paths;
      shortcut_alias =
        _: directory_name: "${command} \"$HOME/${directory_paths.${directory_name}}\"";
      known_shortcuts = filterAttrs shortcut_presence shortcuts;
      aliases = mapAttrs shortcut_alias known_shortcuts;
      unknown_shortcuts = removeAttrs shortcuts (attrNames known_shortcuts);
      shortcut_error =
        alias: directory_name:
        error.mismatch.type {
          path = [
            "shortcuts"
            alias
          ];
          expectation = "the name of a directory of the account";
          finding = directory_name;
        };
      shortcut_errors = attrValues (mapAttrs shortcut_error unknown_shortcuts);
      directory_errors = optionals directory_presence shortcut_errors;
      theme_text = cymenixos.appearance.palette_text theme.palette palette_template;
      theme_files = optional (theme != null) (
        configuration_file "theme.toml" "${writeText "theme.toml" theme_text}"
      );
      fragments =
        role_fragments "video_opener.toml" "@player@" player
        ++ role_fragments "image_opener.toml" "@viewer@" viewer
        ++ document_fragments document_viewer
        ++ role_fragments "table_previewer.toml" "@highlighter@" highlighter
        ++ editor_fragments editor;
      inherit (node) listing;
      inherit (settings.preview) image;
      glow_style = if theme == null then "auto" else glow_styles.${theme.mode};
      foreign_configuration = replaceStrings [ "@glow_style@" ] [ glow_style ] (
        foreign_text "yazi.toml"
      );
      setting_text = ''
        [mgr]
        show_hidden = ${boolToString listing.hidden_files}
        show_symlink = ${boolToString listing.link_targets}

        [preview]
        image_delay = ${toString image.delay.milliseconds}
        max_height = ${toString image.size.height}
        max_width = ${toString image.size.width}

      '';
      configuration_texts = [
        setting_text
        foreign_configuration
      ]
      ++ fragments;
      configuration = writeText "yazi.toml" (concatStrings configuration_texts);
      erasure_bindings = optional (node.deletion == "erasure") erasure_binding;
      stated_bindings = settings.bindings ++ erasure_bindings ++ absent_bindings;
      binding_texts =
        map binding_text stated_bindings
        ++ role_fragments "client_binding.toml" "@client@" client;
      shell_binding = node.shell.binding;
      shell_binding_text = optionalString (
        shell_binding != null
      ) "bindkey -s '${shell_binding}' '${command}\\n'\n";
      shell_initialization = foreign_text "initialization.zsh" + shell_binding_text;
      bindings = writeText "keymap.toml" (concatStrings binding_texts);
      prompt_presence = prompt != null;
      prompt_setup = foreign_text "prompt_setup.lua";
      prompt_setups = optional prompt_presence prompt_setup;
      status_color =
        if theme == null then
          "magenta"
        else
          theme.palette.terminal.regular_colors.magenta;
      status_text = replaceStrings [ "@regular_magenta@" ] [ status_color ] (
        foreign_text "init.lua"
      );
      initialization_texts = [ status_text ] ++ prompt_setups;
      initialization_text = concatStrings initialization_texts;
      initialization = writeText "init.lua" initialization_text;
      role_plugins =
        role_plugin_files client_plugin client
        ++ role_plugin_files prompt_plugin prompt;
      terminal_presence = terminal != null;
      file_chooser_files = optional terminal_presence (
        file_chooser_entry package terminal
      );
      file_chooser_backends = optional terminal_presence file_chooser_backend;
    in
    {
      errors = theme_concern.errors ++ directory_errors;
      interface = {
        default_selection = node.default_manager == entries.adapter;
        inherit aliases;
        application = {
          inherit command;
          media_types = [ "inode/directory" ];
        };
        realization = {
          applications = {
            inherit command;
            desktop_entry = "yazi.desktop";
          };
          home = [
            {
              programs = [
                package
                explorer_program
              ]
              ++ helper_programs
              ++ clipboard_programs;
              files = [
                (configuration_file "yazi.toml" "${configuration}")
                (configuration_file "keymap.toml" "${bindings}")
                (configuration_file "init.lua" "${initialization}")
              ]
              ++ file_chooser_files
              ++ plugin_files
              ++ role_plugins
              ++ theme_files;
            }
          ];
          shell = [
            { initialization.body.z_shell = shell_initialization; }
          ];
          portals = [ { backends = file_chooser_backends; } ];
        };
      };
    };
}
