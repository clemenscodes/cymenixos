{ cymenixos, ... }:
let
  inherit (builtins)
    any
    attrValues
    toJSON
    ;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages)
    lib
    udiskie
    writeShellApplication
    writeText
    ;
  inherit (lib) optionalAttrs;
  inherit (structure) field;
  tray_modes = {
    absence = false;
    automatic = "auto";
    permanent = true;
  };
  tray_kind = type.enumeration [
    "absence"
    "automatic"
    "permanent"
  ];
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  service_presence = panel: panel.notifications != null;
  terminal_program =
    terminal:
    writeShellApplication {
      name = "udiskie-terminal";
      text = ''
        directory="$1"
        cd "$directory"
        exec ${terminal.application.command}
      '';
    };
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
    tray = field tray_kind { default = "absence"; };
    terminal = field presences { default = "presence"; };
  };
  implementation =
    { settings, dependencies, ... }:
    let
      notification_presence =
        dependencies.notifications != null
        || any service_presence (attrValues dependencies.panels);
      terminal = cymenixos.selection.default_interface dependencies.terminals;
      terminal_presence = settings.terminal == "presence" && terminal != null;
      terminal_options = optionalAttrs terminal_presence {
        terminal = "${terminal_program terminal}/bin/udiskie-terminal";
      };
      program_options = {
        inherit (settings) automount;
        notify = settings.notification && notification_presence;
        tray = tray_modes.${settings.tray};
      }
      // terminal_options;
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
