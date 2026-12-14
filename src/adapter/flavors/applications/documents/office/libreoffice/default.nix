{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  command = "libreoffice";
in
adapter {
  port = ports.flavors.applications.documents.office;
  name = "libreoffice";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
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
      interface = {
        default_selection = node.default_office_suite == entries.adapter;
        application = {
          inherit command;
          media_types = [ ];
        };
        realization = {
          applications = {
            inherit command;
            desktop_entry = "startcenter.desktop";
          };
          home = [ { programs = [ settings.package ]; } ];
        };
      };
    };
}
