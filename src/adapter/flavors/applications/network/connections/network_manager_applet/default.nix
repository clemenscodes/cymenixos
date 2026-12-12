{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (builtins) any attrValues;
  inherit (packages.lib) optional;
  tray_presence = panel: panel.tray == "presence";
in
adapter {
  port = ports.flavors.applications.network.connections;
  name = "network_manager_applet";
  receivers = [ ports.preferences ];
  settings = structure "network_manager_applet" {
    package = structure.field type.derivation {
      default = packages.networkmanagerapplet;
    };
  };
  implementation =
    { settings, dependencies, ... }:
    let
      inherit (settings) package;
      tray = any tray_presence (attrValues dependencies.panels);
      applet_service = {
        name = "network_manager_applet";
        invocation = process.invocation "${package}/bin/nm-applet" (
          optional tray "--indicator"
        );
      };
    in
    {
      contributions = [
        (contribution ports.preferences {
          programs = [ package ];
          session.services.graphical_session = [ applet_service ];
        })
      ];
    };
}
