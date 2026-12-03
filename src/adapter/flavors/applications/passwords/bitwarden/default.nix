{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    type
    ;
  inherit (packages) bitwarden-cli bitwarden-desktop;
  inherit (ports) preferences;
  inherit (ports.flavors.session) desktop;
  inherit (cymenixos.linux) applications;
  chromium_arguments = applications.chromium_arguments { inherit packages; };
  argument_package = applications.argument_package { inherit packages; };
in
adapter {
  port = ports.flavors.applications.passwords;
  name = "bitwarden";
  receivers = [ preferences ];
  dependencies.desktop = type.option (type.adapter desktop);
  implementation =
    { dependencies, ... }:
    let
      inherit (dependencies) desktop;
      arguments = chromium_arguments { inherit desktop; };
      desktop_package = argument_package {
        package = bitwarden-desktop;
        command = "bitwarden";
        inherit arguments;
      };
      package = if desktop != null then desktop_package else bitwarden-cli;
    in
    {
      contributions = [
        (contribution preferences {
          programs = [ package ];
          persistence.directories = [ ".config/Bitwarden" ];
        })
      ];
    };
}
