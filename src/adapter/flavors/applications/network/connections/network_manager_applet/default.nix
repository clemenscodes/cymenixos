{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    ;
  inherit (packages) networkmanagerapplet;
  applet_service = {
    name = "network_manager_applet";
    invocation = process.invocation "${networkmanagerapplet}/bin/nm-applet" [
      "--indicator"
    ];
  };
in
adapter {
  port = ports.flavors.applications.network.connections;
  name = "network_manager_applet";
  receivers = [ ports.preferences ];
  implementation = _: {
    contributions = [
      (contribution ports.preferences {
        programs = [ networkmanagerapplet ];
        session.services.graphical_session = [ applet_service ];
      })
    ];
  };
}
