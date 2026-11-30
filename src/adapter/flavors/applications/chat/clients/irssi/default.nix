{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages) irssi lib writeText;
  inherit (lib) escape;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
  template = readFile ./foreign_code/config;
in
adapter {
  port = clients;
  name = "irssi";
  receivers = [ preferences ];
  settings = structure "irssi" {
    nick = field type.text { };
  };
  implementation =
    { settings, ... }:
    let
      nick = escape [ ''"'' ] settings.nick;
      configuration_text = replaceStrings [ "@nick@" ] [ nick ] template;
      configuration = writeText "irssi-config" configuration_text;
    in
    {
      interface = {
        command = "irssi";
        desktop_entry = null;
        media_types = [ ];
      };
      contributions = [
        (contribution preferences {
          programs = [ irssi ];
          files = [
            {
              path = ".irssi/config";
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}
