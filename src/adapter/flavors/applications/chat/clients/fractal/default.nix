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
  inherit (packages) fractal;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
in
adapter {
  port = clients;
  name = "fractal";
  receivers = [ preferences ];
  settings = structure "fractal" {
    package = field type.derivation { default = fractal; };
  };
  implementation =
    { settings, ... }:
    {
      interface.application = {
        command = "fractal";
        desktop_entry = "org.gnome.Fractal.desktop";
        window_class = "org.gnome.Fractal";
        media_types = [ ];
      };
      contributions = [
        (contribution preferences { programs = [ settings.package ]; })
      ];
    };
}
