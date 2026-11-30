{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (ports) preferences;
  inherit (structure) field;
in
adapter {
  port = ports.flavors.applications.images.editor;
  name = "gimp";
  receivers = [ preferences ];
  settings = structure "gimp" {
    package = field type.derivation { default = packages.gimp; };
  };
  implementation =
    { settings, ... }:
    {
      interface = {
        command = "gimp";
        desktop_entry = "gimp.desktop";
        media_types = [ ];
      };
      contributions = [
        (contribution preferences { programs = [ settings.package ]; })
      ];
    };
}
