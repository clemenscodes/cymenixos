{ cymenixos, ... }:
let
  inherit (builtins) toJSON;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages) udiskie writeText;
  inherit (structure) field;
  tray_modes = {
    automatic = "auto";
    permanent = true;
  };
  tray_kind = type.enumeration [
    "automatic"
    "permanent"
  ];
  tray_service = {
    name = "udiskie";
    invocation = process.invocation "${udiskie}/bin/udiskie" [ ];
  };
in
adapter {
  port = ports.flavors.applications.files.removable_storage;
  name = "udiskie";
  receivers = [ ports.preferences ];
  settings = structure "udiskie" {
    automount = field type.boolean { default = true; };
    notification = field type.boolean { default = true; };
    tray = field tray_kind { default = "automatic"; };
  };
  implementation =
    { settings, ... }:
    let
      program_options = {
        inherit (settings) automount;
        notify = settings.notification;
        tray = tray_modes.${settings.tray};
      };
      configuration = writeText "config.yml" (toJSON {
        inherit program_options;
      });
    in
    {
      contributions = [
        (contribution ports.preferences {
          programs = [ udiskie ];
          files = [
            {
              path = ".config/udiskie/config.yml";
              source = "${configuration}";
            }
          ];
          session.services.graphical_session = [ tray_service ];
        })
      ];
    };
}
