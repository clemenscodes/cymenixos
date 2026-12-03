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
  inherit (builtins) concatStringsSep;
  inherit (packages) discord;
  inherit (structure) list_field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
  inherit (ports.flavors.session) desktop;
  chromium_arguments = cymenixos.linux.applications.chromium_arguments {
    inherit packages;
  };
in
adapter {
  port = clients;
  name = "discord";
  receivers = [ preferences ];
  dependencies.desktop = type.option (type.adapter desktop);
  settings = structure "discord" {
    arguments = list_field type.text;
  };
  implementation =
    { settings, dependencies, ... }:
    let
      client_arguments = chromium_arguments {
        inherit (dependencies) desktop;
        inherit (settings) arguments;
        activations = [ "WebRTCPipeWireCapturer" ];
      };
      command_line = concatStringsSep " " client_arguments;
      package = discord.override { commandLineArgs = command_line; };
    in
    {
      interface.application = {
        command = "discord";
        desktop_entry = "discord.desktop";
        media_types = [ "x-scheme-handler/discord" ];
      };
      contributions = [
        (contribution preferences {
          programs = [ package ];
          persistence.directories = [ ".config/discord" ];
        })
      ];
    };
}
