{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) fractal;
  inherit (core.module_system) adapter contribution;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
in
adapter {
  port = clients;
  name = "fractal";
  receivers = [ preferences ];
  implementation = _: {
    interface = {
      command = "fractal";
      desktop_entry = "org.gnome.Fractal.desktop";
      media_types = [ ];
    };
    contributions = [ (contribution preferences { programs = [ fractal ]; }) ];
  };
}
