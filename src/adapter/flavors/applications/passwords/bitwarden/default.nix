{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (packages) bitwarden-cli bitwarden-desktop;
  inherit (ports.flavors.session) desktop;
  inherit (cymenixos.linux) applications;
  chromium_arguments =
    cymenixos.tree.families."flavors/applications/chromium_runtime".arguments;
  argument_package = applications.argument_package { inherit packages; };
  client_packages = structure "bitwarden packages" {
    desktop = field type.derivation { default = bitwarden-desktop; };
    command_line = field type.derivation { default = bitwarden-cli; };
  };
in
adapter {
  port = ports.flavors.applications.passwords;
  name = "bitwarden";
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  dependencies.desktop = type.option (type.adapter desktop);
  settings = structure "bitwarden" {
    packages = field client_packages { default = { }; };
  };
  implementation =
    { settings, dependencies, ... }:
    let
      inherit (dependencies) desktop;
      arguments = chromium_arguments { inherit desktop; };
      desktop_package = argument_package {
        package = settings.packages.desktop;
        command = "bitwarden";
        inherit arguments;
      };
      package =
        if desktop != null then desktop_package else settings.packages.command_line;
    in
    {
      interface.realization = {
        home = [
          {
            programs = [ package ];
            persistence.directories = [ ".config/Bitwarden" ];
          }
        ];
      };
    };
}
