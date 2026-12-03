{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    type
    ;
  inherit (packages) teams-for-linux;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
  inherit (ports.flavors.session) desktop;
  inherit (cymenixos.linux) applications;
  chromium_arguments = applications.chromium_arguments { inherit packages; };
  argument_package = applications.argument_package { inherit packages; };
  command = "teams-for-linux";
in
adapter {
  port = clients;
  name = "teams_for_linux";
  receivers = [ preferences ];
  dependencies.desktop = type.option (type.adapter desktop);
  implementation =
    { dependencies, ... }:
    let
      arguments = chromium_arguments { inherit (dependencies) desktop; };
      package = argument_package {
        package = teams-for-linux;
        inherit command arguments;
      };
    in
    {
      interface.application = {
        inherit command;
        desktop_entry = "teams-for-linux.desktop";
        media_types = [ "x-scheme-handler/msteams" ];
      };
      contributions = [
        (contribution preferences {
          programs = [ package ];
          persistence.directories = [ ".config/teams-for-linux" ];
        })
      ];
    };
}
