{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (builtins) any attrValues;
  inherit (packages.lib) optional;
  tray_presence = panel: panel.tray;
in
adapter {
  port = ports.flavors.applications.network.connections;
  name = "network_manager_applet";
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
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
      interface.realization = {
        home = [
          {
            programs = [ package ];
            session.services.graphical_session = [ applet_service ];
          }
        ];
      };
    };
}
