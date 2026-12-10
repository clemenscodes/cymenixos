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
    {
      settings,
      node,
      entries,
      ...
    }:
    {
      interface.default = node.default_office_suite == entries.adapter;
      interface.application = {
        command = "libreoffice";
        desktop_entry = "startcenter.desktop";
        media_types = [ ];
      };
      contributions = [
        (contribution preferences { programs = [ settings.package ]; })
      ];
    };
}
