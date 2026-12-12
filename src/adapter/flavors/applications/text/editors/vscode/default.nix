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
    attrNames
    concatStringsSep
    fromJSON
    listToAttrs
    readFile
    replaceStrings
    toJSON
    ;
  inherit (packages)
    coreutils
    diffutils
    jq
    lib
    rust-analyzer
    sqlite
    vscode-extensions
    vscode-utils
    writeShellApplication
    writeText
    ;
  inherit (vscode-extensions)
    angular
    arrterian
    asvetliakov
    bierner
    bradlc
    catppuccin
    dbaeumer
    editorconfig
    esbenp
    fill-labs
    firsttris
    jnoortheen
    kamadorueda
    mkhl
    ms-azuretools
    ms-vscode
    ms-vscode-remote
    mskelton
    pkief
    redhat
    rust-lang
    tamasfe
    vscode-icons-team
    vspacecode
    ;
  inherit (lib)
    filterAttrs
    mapNullable
    nameValuePair
    optional
    optionalAttrs
    ;
  inherit (structure) field list_field option_field;
  inherit (cymenixos.process) invocation program_step;
  inherit (cymenixos.process.structures) duration;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  inherit (ports.flavors.security) keyring;
  inherit (ports.flavors.applications) terminal;
  inherit (cymenixos.selection) default_interface;
  default_variables = cymenixos.linux.applications.default_variables {
    inherit packages;
  };
  chromium_arguments = cymenixos.linux.applications.chromium_arguments {
    inherit packages;
  };
  font_keys = [
    "chat.editor.fontFamily"
    "debug.console.fontFamily"
    "editor.codeLensFontFamily"
    "editor.fontFamily"
    "editor.inlayHints.fontFamily"
    "editor.inlineSuggest.fontFamily"
    "scm.inputFontFamily"
    "terminal.integrated.fontFamily"
  ];
  family_settings =
    family:
    let
      family_entry = key: nameValuePair key family;
    in
    listToAttrs (map family_entry font_keys);
  font_settings =
    font:
    let
      ligatures = font.features.ligatures == "presence";
      size_settings."editor.fontSize" = font.size;
      ligature_settings = {
        "editor.fontLigatures" = ligatures;
        "terminal.integrated.fontLigatures.enabled" = ligatures;
      };
    in
    optionalAttrs (font != null) (
      family_settings font.family // size_settings // ligature_settings
    );
  theme_names = {
    dark_mode = "One Dark Darker";
    light_mode = "Default Light Modern";
  };
  theme_template = readFile ./foreign_code/theme.json;
  palette_settings =
    theme:
    let
      name = theme_names.${theme.mode};
      palette_template = replaceStrings [ "@theme_name@" ] [ name ] theme_template;
    in
    fromJSON (cymenixos.appearance.palette_text theme.palette palette_template);
  terminal_settings =
    terminal_interface:
    optionalAttrs (terminal_interface != null) {
      "terminal.external.linuxExec" = terminal_interface.application.command;
    };
  difference_files = [
    "original"
    "revision"
  ];
  merge_files = [
    "current_version"
    "incoming_version"
    "base"
    "result"
  ];
  user_directory = ".config/Code/User";
  extension_directory = ".vscode/extensions";
  command = "code";
  password_stores.secret_service = "gnome-libsecret";
  password_argument =
    stated_keyring:
    "--password-store=${password_stores.${stated_keyring.protocol}}";
  display_arguments = [
    "--ozone-platform-hint=auto"
    "--enable-wayland-ime"
  ];
  foreign_settings = fromJSON (readFile ./foreign_code/settings.json);
  binding_fields = {
    key = field type.text { };
    name = field type.text { };
    command = option_field type.text;
    commands = list_field type.text;
    arguments = option_field type.text;
    condition = option_field type.text;
  };
  command_kinds = [
    "command"
    "commands"
  ];
  group_kinds = [ "bindings" ] ++ command_kinds;
  command_binding = structure "which key command" (
    binding_fields // { kind = field (type.enumeration command_kinds) { }; }
  );
  group_binding = structure "which key binding" (
    binding_fields
    // {
      kind = field (type.enumeration group_kinds) { };
      bindings = list_field command_binding;
    }
  );
  value_presence = _: value: value != null && value != [ ];
  command_entry =
    binding:
    filterAttrs value_presence {
      inherit (binding)
        key
        name
        command
        commands
        ;
      type = binding.kind;
      args = binding.arguments;
      when = binding.condition;
    };
  group_entry =
    binding:
    let
      bindings = map command_entry binding.bindings;
    in
    command_entry binding // filterAttrs value_presence { inherit bindings; };
  marketplace_extensions = [
    mskelton.one-dark-theme
    asvetliakov.vscode-neovim
    vscode-icons-team.vscode-icons
    catppuccin.catppuccin-vsc
    pkief.material-icon-theme
    vspacecode.whichkey
    ms-vscode-remote.remote-wsl
    angular.ng-template
    ms-azuretools.vscode-containers
    fill-labs.dependi
    ms-azuretools.vscode-docker
    editorconfig.editorconfig
    dbaeumer.vscode-eslint
    tamasfe.even-better-toml
    firsttris.vscode-jest-runner
    bierner.markdown-mermaid
    arrterian.nix-env-selector
    jnoortheen.nix-ide
    mkhl.direnv
    kamadorueda.alejandra
    esbenp.prettier-vscode
    rust-lang.rust-analyzer
    bradlc.vscode-tailwindcss
    redhat.vscode-yaml
    ms-vscode-remote.remote-ssh-edit
    ms-vscode-remote.remote-ssh
    ms-vscode.remote-explorer
  ];
  extension_packages = structure "vscode extension packages" {
    marketplace = field (type.list type.derivation) {
      default = marketplace_extensions;
    };
    machine = list_field type.derivation;
  };
  neovim_extension = structure "vscode neovim" {
    program = option_field type.text;
  };
  which_key_extension = structure "vscode which key" {
    bindings = list_field group_binding;
  };
  vscode_extensions = structure "vscode extensions" {
    packages = field extension_packages { default = { }; };
    neovim = field neovim_extension { default = { }; };
    which_key = field which_key_extension { default = { }; };
  };
  formatting = structure "vscode formatting" {
    trigger = option_field (
      type.enumeration [
        "save"
        "manual"
      ]
    );
  };
  saving_triggers = {
    manual = "off";
    delay = "afterDelay";
    focus_change = "onFocusChange";
    window_change = "onWindowChange";
  };
  saving = structure "vscode saving" {
    trigger = option_field (type.enumeration (attrNames saving_triggers));
    delay = option_field duration;
  };
  line_endings = {
    lf = "\n";
    crlf = "\r\n";
  };
  editing = structure "vscode editing" {
    formatting = field formatting { default = { }; };
    saving = field saving { default = { }; };
    line_ending = option_field (type.enumeration (attrNames line_endings));
  };
  visibilities = type.enumeration [
    "shown"
    "hidden"
  ];
  layout = structure "vscode layout" {
    minimap = option_field visibilities;
    scroll_bars = option_field visibilities;
  };
  restoration = structure "vscode scrollback restoration" {
    lines = option_field type.integer;
  };
  scrollback = structure "vscode scrollback" {
    lines = option_field type.integer;
    restoration = field restoration { default = { }; };
  };
  selection = structure "vscode terminal selection" {
    copying = option_field (
      type.enumeration [
        "automatic"
        "manual"
      ]
    );
  };
  terminal_structure = structure "vscode terminal" {
    scrollback = field scrollback { default = { }; };
    selection = field selection { default = { }; };
  };
  banners = {
    always = "always";
    until_dismissal = "untilDismissed";
    never = "never";
  };
  untrusted_files = {
    prompt = "prompt";
    opening = "open";
    new_window = "newWindow";
  };
  trust = structure "vscode trust" {
    banner = option_field (type.enumeration (attrNames banners));
    untrusted_files = option_field (type.enumeration (attrNames untrusted_files));
  };
  shell_settings = structure "vscode shell" {
    aliases = field (type.map type.text) { default = { }; };
  };
  binding = structure "vscode binding" {
    key = field type.text { };
    command = field type.text { };
    condition = option_field type.text;
    arguments = option_field type.text;
  };
  enumerated_value = values: name: if name == null then null else values.${name};
  minimap_values = {
    shown = true;
    hidden = false;
  };
  scroll_bar_values = {
    shown = "auto";
    hidden = "hidden";
  };
  formatting_values = {
    save = true;
    manual = false;
  };
  copying_values = {
    automatic = true;
    manual = false;
  };
  milliseconds = stated_duration: stated_duration.milliseconds;
  behaviour_settings =
    settings:
    let
      inherit (settings) editing layout trust;
      inherit (settings.terminal) scrollback;
      scroll_bar = enumerated_value scroll_bar_values layout.scroll_bars;
    in
    filterAttrs value_presence {
      "editor.formatOnSave" =
        enumerated_value formatting_values editing.formatting.trigger;
      "files.autoSave" = enumerated_value saving_triggers editing.saving.trigger;
      "files.autoSaveDelay" = mapNullable milliseconds editing.saving.delay;
      "files.eol" = enumerated_value line_endings editing.line_ending;
      "editor.minimap.enabled" = enumerated_value minimap_values layout.minimap;
      "editor.scrollbar.horizontal" = scroll_bar;
      "editor.scrollbar.vertical" = scroll_bar;
      "terminal.integrated.scrollback" = scrollback.lines;
      "terminal.integrated.persistentSessionScrollback" =
        scrollback.restoration.lines;
      "terminal.integrated.copyOnSelection" =
        enumerated_value copying_values settings.terminal.selection.copying;
      "security.workspace.trust.banner" = enumerated_value banners trust.banner;
      "security.workspace.trust.untrustedFiles" =
        enumerated_value untrusted_files trust.untrusted_files;
    };
  binding_entry =
    stated_binding:
    filterAttrs value_presence {
      inherit (stated_binding) key command;
      when = stated_binding.condition;
      args = stated_binding.arguments;
    };
  extension_identifier = extension: extension.vscodeExtUniqueId;
  extension_link =
    extension:
    let
      identifier = extension_identifier extension;
    in
    {
      path = "${extension_directory}/${identifier}";
      target = "${extension}/share/vscode/extensions/${identifier}";
    };
  user_file = name: source: {
    path = "${user_directory}/${name}";
    inherit source;
  };
  view_order_script = writeShellApplication {
    name = "vscode-view-order";
    runtimeInputs = [
      sqlite
      jq
    ];
    text = readFile ./foreign_code/view_order.sh;
  };
  view_order_program = "${view_order_script}/bin/vscode-view-order";
  view_order_step = program_step "vscode_view_order" view_order_program [ ] [ ];
  registry_step =
    command_package: extension_list:
    let
      registry_script = writeShellApplication {
        name = "vscode-extension-registry";
        runtimeInputs = [
          command_package
          coreutils
          diffutils
        ];
        text = readFile ./extension_registry.sh;
      };
      registry_program = "${registry_script}/bin/vscode-extension-registry";
      registry_arguments = [ "${extension_list}" ];
    in
    program_step "vscode_extension_registry" registry_program registry_arguments
      [ ];
in
adapter {
  port = ports.flavors.applications.text.editors;
  name = "vscode";
  receivers = [
    shell
    preferences
  ];
  dependencies = {
    keyring = type.option (type.adapter keyring);
    terminals = type.map (type.adapter terminal);
  };
  settings = structure "vscode" {
    package = field type.derivation { default = packages.vscode; };
    extensions = field vscode_extensions { default = { }; };
    editing = field editing { default = { }; };
    layout = field layout { default = { }; };
    terminal = field terminal_structure { default = { }; };
    trust = field trust { default = { }; };
    bindings = list_field binding;
    shell = field shell_settings { default = { }; };
    icon_theme = option_field type.text;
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
      inherit (settings) package extensions;
      inherit (extensions) neovim which_key;
      inherit (extensions.packages) marketplace machine;
      keyring_presence = dependencies.keyring != null;
      password_arguments = optional keyring_presence (
        password_argument dependencies.keyring
      );
      editor_arguments = chromium_arguments {
        desktop = null;
        arguments = password_arguments ++ display_arguments;
        activations = [ "WaylandWindowDecorations" ];
      };
      editor_package = package.override {
        commandLineArgs = concatStringsSep " " editor_arguments;
      };
      installed_extensions = marketplace ++ machine;
      which_key_presence = which_key.bindings != [ ];
      which_key_settings = optionalAttrs which_key_presence {
        "whichkey.bindings" = map group_entry which_key.bindings;
      };
      neovim_presence = neovim.program != null;
      neovim_settings = optionalAttrs neovim_presence {
        "vscode-neovim.neovimExecutablePaths.linux" = neovim.program;
      };
      server_settings = {
        "remote.SSH.defaultExtensions" = map extension_identifier marketplace;
        "rust-analyzer.server.path" = "${rust-analyzer}/bin/rust-analyzer";
      };
      extension_settings = neovim_settings // which_key_settings;
      monospace_font_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.monospace;
        interface = dependencies.fonts.monospace;
        exception = node.appearance.fonts.monospace;
        path = [
          "appearance"
          "fonts"
          "monospace"
        ];
      };
      monospace_font = monospace_font_concern.value;
      monospace_settings = font_settings monospace_font;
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
      terminal = default_interface dependencies.terminals;
      terminal_part = terminal_settings terminal;
      icon_settings = optionalAttrs (settings.icon_theme != null) {
        "workbench.iconTheme" = settings.icon_theme;
      };
      environment_settings =
        monospace_settings // terminal_part // theme_settings // icon_settings;
      tool_settings = server_settings // extension_settings;
      user_settings =
        foreign_settings
        // behaviour_settings settings
        // environment_settings
        // tool_settings;
      program = "${editor_package}/bin/${command}";
      comparison_invocation = invocation program;
      settings_file = writeText "settings.json" (toJSON user_settings);
      bindings_file = writeText "keybindings.json" (
        toJSON (map binding_entry settings.bindings)
      );
      extension_list = writeText "extensions-immutable.json" (
        vscode-utils.toExtensionJson installed_extensions
      );
      default_presence = node.default_editor == entries.adapter;
      variables = default_variables {
        variable_name = "EDITOR";
        default = default_presence;
        inherit command;
      };
    in
    {
      errors = monospace_font_concern.errors ++ bound_theme_concern.errors;
      interface = {
        default = default_presence;
        application = {
          inherit command;
          desktop_entry = "code.desktop";
          media_types = [ ];
        };
        surface = "window";
        position.invocation = comparison_invocation [
          "--goto"
          "@file@:@line@"
        ];
        comparison = {
          difference = {
            invocation = comparison_invocation [
              "--wait"
              "--diff"
            ];
            files = difference_files;
          };
          merge = {
            invocation = comparison_invocation [
              "--wait"
              "--merge"
            ];
            files = merge_files;
          };
        };
      };
      contributions = [
        (contribution shell { inherit (settings.shell) aliases; })
        (contribution preferences {
          programs = [ editor_package ];
          session = { inherit variables; };
          files = [
            (user_file "settings.json" "${settings_file}")
            (user_file "keybindings.json" "${bindings_file}")
          ];
          links = map extension_link installed_extensions;
          activation.steps = [
            (registry_step package extension_list)
            view_order_step
          ];
          persistence.directories = [
            ".vscode"
            ".config/Code"
          ];
        })
      ];
    };
}
