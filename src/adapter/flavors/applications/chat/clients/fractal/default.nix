{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    ;
  inherit (packages) fractal;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
in
adapter {
  port = clients;
  name = "fractal";
  receivers = [ preferences ];
  implementation = _: {
    interface.application = {
      command = "fractal";
      desktop_entry = "org.gnome.Fractal.desktop";
      media_types = [ ];
    };
    contributions = [ (contribution preferences { programs = [ fractal ]; }) ];
  };
}
