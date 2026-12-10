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
  inherit (builtins) readFile;
  inherit (packages) lib;
  inherit (lib) optional trim;
  inherit (cymenixos.linux) checkout;
  inherit (structure) field;
  inherit (cymenixos.process) invocation;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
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
  configuration_link = directory: {
    path = ".config/nvim";
    target = directory;
  };
in
adapter {
  port = ports.flavors.applications.text.editors;
  name = "neovim";
  receivers = [
    shell
    preferences
  ];
  settings = structure "neovim" {
    package = field type.derivation { default = packages.neovim; };
    configuration_directory = field (type.option type.text) { default = null; };
    configuration_source = field (type.option type.text) { default = null; };
  };
  implementation =
    {
      node,
      settings,
      entries,
      ...
    }:
    let
      inherit (settings) package configuration_directory configuration_source;
      command = "nvim";
      program = "${package}/bin/${command}";
      configuration_presence = configuration_directory != null;
      links = optional configuration_presence (
        configuration_link configuration_directory
      );
      checkout_presence = configuration_presence && configuration_source != null;
      checkout_step = checkout {
        inherit packages;
        name = "${entries.adapter}_configuration_checkout";
        target = configuration_directory;
        source = configuration_source;
      };
      checkout_steps = optional checkout_presence checkout_step;
      default_presence = node.default_editor == entries.adapter;
      variables = default_variables {
        variable_name = "EDITOR";
        default = default_presence;
        inherit command;
      };
    in
    {
      interface = {
        default = default_presence;
        application = {
          inherit command;
          desktop_entry = "nvim.desktop";
          media_types = [
            "application/x-pie-executable"
            "application/octet-stream"
            "application/x-object"
          ];
        };
        surface = "terminal";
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
      contributions = [
        (contribution shell {
          aliases = {
            nvim = program;
            vim = program;
            vi = program;
          };
          initialization.body.zsh = readFile ./foreign_code/initialization.zsh;
        })
        (contribution preferences {
          programs = [ package ];
          inherit links;
          activation.steps = checkout_steps;
          session = { inherit variables; };
          persistence.directories = [
            ".local/state/nvim"
            ".local/share/nvim"
            ".cache/nvim"
          ];
        })
      ];
    };
}
