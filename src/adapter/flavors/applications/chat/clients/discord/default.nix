{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages) discord;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
in
adapter {
  port = clients;
  name = "discord";
  receivers = [ preferences ];
  settings = structure "discord" {
    arguments = field (type.list type.text) {
      default = [
        "--ozone-platform=wayland"
        "--enable-features=UseOzonePlatform,WebRTCPipeWireCapturer"
      ];
    };
  };
  implementation =
    { settings, ... }:
    let
      command_line = concatStringsSep " " settings.arguments;
      package = discord.override { commandLineArgs = command_line; };
    in
    {
      interface = {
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
