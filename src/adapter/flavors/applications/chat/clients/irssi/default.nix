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
  inherit (builtins) readFile replaceStrings;
  inherit (packages) irssi lib writeText;
  inherit (lib) escape;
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
      interface.application = {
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
