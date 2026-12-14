{ cymenixos, ... }:
let
  inherit (builtins) readFile;
  inherit (packages) lib writeShellApplication writeText;
  inherit (lib) optional;
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  configuration_template = readFile ./foreign_code/config.toml;
  configuration_text =
    palette: cymenixos.appearance.palette_text palette configuration_template;
in
adapter {
  port = ports.flavors.session.shell.selection;
  name = "television";
  kernel_interfaces = [ "linux" ];
  realizations = [ "home" ];
  settings = structure "television" {
    package = structure.field type.derivation { default = packages.television; };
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
      television = settings.package;
      picker =
        name: script:
        writeShellApplication {
          inherit name;
          runtimeInputs = [ television ];
          text = readFile script;
        };
      file_picker = picker "television-files" ./file_picker.sh;
      line_picker = picker "television-lines" ./line_picker.sh;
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
      configuration = writeText "config.toml" (configuration_text theme.palette);
      configuration_file = {
        path = ".config/television/config.toml";
        source = "${configuration}";
      };
      configuration_files = optional (theme != null) configuration_file;
    in
    {
      inherit (theme_concern) errors;
      interface = {
        pickers = {
          files = "${file_picker}/bin/television-files";
          lines = "${line_picker}/bin/television-lines";
        };
        program = "${television}/bin/tv";
        default_selector = node.default_selector == entries.adapter;
        realization.home = [
          {
            programs = [ television ];
            files = configuration_files;
          }
        ];
      };
    };
}
