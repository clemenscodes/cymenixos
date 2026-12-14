{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (packages) fractal;
  inherit (structure) field;
  inherit (ports.flavors.applications.chat) clients;
  command = "fractal";
in
adapter {
  port = clients;
  name = "fractal";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  settings = structure "fractal" {
    package = field type.derivation { default = fractal; };
  };
  implementation =
    { settings, ... }:
    {
      interface.application = {
        inherit command;
        media_types = [ ];
      };
      interface.realization = {
        applications = {
          inherit command;
          desktop_entry = "org.gnome.Fractal.desktop";
          window_class = "org.gnome.Fractal";
        };
        home = [ { programs = [ settings.package ]; } ];
      };
    };
}
