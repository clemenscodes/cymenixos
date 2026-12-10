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
    {
      settings,
      node,
      entries,
      ...
    }:
    {
      interface.default = node.default_editor == entries.adapter;
      interface.application = {
        command = "gimp";
        desktop_entry = "gimp.desktop";
        media_types = [ ];
      };
      contributions = [
        (contribution preferences { programs = [ settings.package ]; })
      ];
    };
}
