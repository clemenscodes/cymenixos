{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins) concatStringsSep readFile replaceStrings;
  inherit (packages)
    lib
    linkFarm
    makeWrapper
    symlinkJoin
    writeText
    ;
  inherit (lib)
    escapeShellArg
    genAttrs
    mapAttrsToList
    optional
    trim
    ;
  inherit (cymenixos.linux) checkout;
  inherit (structure) field list_field;
  inherit (cymenixos.process) invocation;
  invocation_structure = cymenixos.process.structures.invocation;
  position_value =
    position_invocation:
    if position_invocation == null then
      null
    else
      { invocation = position_invocation; };
  default_variables = cymenixos.linux.applications.default_variables {
    inherit packages;
  };
  merge_layout = trim (readFile ./foreign_code/merge_layout.vim);
  difference_arguments = [
    "-R"
    "-f"
    "-d"
    "-c"
    "wincmd l"
  ];
  merge_arguments = [
    "-f"
    "-c"
    merge_layout
  ];
  shell_settings = structure "neovim shell" {
    aliases = list_field type.text;
    bindings = field (type.map type.text) { default = { }; };
  };
  binding_line =
    key: command:
    "bindkey -s ${escapeShellArg key} ${escapeShellArg "${command}\\n"}";
  bindings_text =
    bindings:
    if bindings == { } then
      null
    else
      concatStringsSep "\n" (mapAttrsToList binding_line bindings) + "\n";
  palette_template = readFile ./foreign_code/palette.lua;
  background_modes = {
    dark_mode = "dark";
    light_mode = "light";
  };
  palette_text =
    theme:
    replaceStrings [ "@mode@" ] [ background_modes.${theme.mode} ] (
      cymenixos.appearance.palette_text theme.palette palette_template
    );
  palette_directory =
    theme:
    linkFarm "neovim-palette" [
      {
        name = "colors/palette.lua";
        path = writeText "palette.lua" (palette_text theme);
      }
      {
        name = "plugin/palette.lua";
        path = ./foreign_code/activation.lua;
      }
    ];
  palette_package =
    package: theme:
    symlinkJoin {
      inherit (package) name;
      paths = [ package ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        wrapProgram "$out/bin/nvim" \
          --add-flags "--cmd 'set runtimepath^=${palette_directory theme}'"
      '';
    };
  configuration_link = directory: {
    path = ".config/nvim";
    target = directory;
  };
in
adapter {
  port = ports.flavors.applications.text.editors;
  name = "neovim";
  realizations = [
    "applications"
    "home"
    "shell"
  ];
  kernel_interfaces = [ "linux" ];
  settings = structure "neovim" {
    package = field type.derivation { default = packages.neovim; };
    configuration_directory = field (type.option type.text) { default = null; };
    configuration_source = field (type.option type.text) { default = null; };
    shell = field shell_settings { default = { }; };
    position = field (type.option invocation_structure) { default = null; };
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
      inherit (settings) configuration_directory configuration_source;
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
      editor_package =
        if theme == null then
          settings.package
        else
          palette_package settings.package theme;
      command = "nvim";
      program = "${editor_package}/bin/${command}";
      configuration_presence = configuration_directory != null;
      links = optional configuration_presence (
        configuration_link configuration_directory
      );
      checkout_presence = configuration_presence && configuration_source != null;
      checkout_invocation = checkout {
        inherit packages;
        target = configuration_directory;
        source = configuration_source;
      };
      checkout_invocations = optional checkout_presence checkout_invocation;
      default_presence = node.default_editor == entries.adapter;
      variables = default_variables {
        variable_name = "EDITOR";
        default = default_presence;
        inherit command;
      };
    in
    {
      inherit (theme_concern) errors;
      interface = {
        default_selection = default_presence;
        aliases = genAttrs settings.shell.aliases (_: program);
        application = {
          inherit command;
          media_types = [
            "application/x-pie-executable"
            "application/octet-stream"
            "application/x-object"
          ];
        };
        surface = "terminal";
        position = position_value settings.position;
        comparison = {
          difference = {
            invocation = invocation program difference_arguments;
            files = [
              "original"
              "revision"
            ];
          };
          merge = {
            invocation = invocation program merge_arguments;
            files = [
              "current_version"
              "base"
              "incoming_version"
              "result"
            ];
          };
        };
      };
      interface.realization = {
        applications = {
          inherit command;
          desktop_entry = "nvim.desktop";
        };
        home = [
          {
            programs = [ editor_package ];
            inherit links;
            activation = checkout_invocations;
            session = { inherit variables; };
            persistence.directories = [
              ".local/state/nvim"
              ".local/share/nvim"
              ".cache/nvim"
            ];
          }
        ];
        shell = [
          {
            initialization.body.z_shell = bindings_text settings.shell.bindings;
          }
        ];
      };
    };
}
