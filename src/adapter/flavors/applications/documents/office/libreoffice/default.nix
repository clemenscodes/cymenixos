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
  inherit (structure) field;
  inherit (ports) preferences;
in
adapter {
  port = ports.flavors.applications.documents.office;
  name = "libreoffice";
  receivers = [ preferences ];
  settings = structure "libreoffice" {
    package = field type.derivation { default = packages.libreoffice; };
  };
  implementation =
    { settings, ... }:
    {
      interface = {
        command = "libreoffice";
        desktop_entry = "startcenter.desktop";
        media_types = [ ];
      };
      contributions = [
        (contribution preferences { programs = [ settings.package ]; })
      ];
    };
}
