{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile;
  inherit (packages) lib;
  inherit (lib) optional trim;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core.process) invocation;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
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
  };
  implementation =
    {
      settings,
      ...
    }:
    let
      inherit (settings) package configuration_directory;
      command = "nvim";
      program = "${package}/bin/${command}";
      configuration_presence = configuration_directory != null;
      links = optional configuration_presence (
        configuration_link configuration_directory
      );
    in
    {
      interface = {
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
        })
        (contribution preferences {
          programs = [ package ];
          inherit links;
          persistence.directories = [
            ".local/state/nvim"
            ".local/share/nvim"
            ".cache/nvim"
          ];
        })
      ];
    };
}
