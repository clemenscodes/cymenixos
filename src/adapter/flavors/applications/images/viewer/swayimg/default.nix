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
  inherit (builtins) concatStringsSep readFile replaceStrings;
  inherit (packages) writeText;
  inherit (ports) preferences;
  inherit (structure) field;
  media_types = [
    "image/jpeg"
    "image/png"
    "image/gif"
    "image/webp"
    "image/bmp"
    "image/tiff"
    "image/avif"
    "image/heif"
    "image/heic"
    "image/svg+xml"
    "image/x-portable-pixmap"
    "image/x-portable-bitmap"
    "image/x-tga"
  ];
  media_type_text = concatStringsSep ";" media_types;
  template = readFile ./foreign_code/swayimg.desktop;
  entry_text = replaceStrings [ "@media_types@" ] [ media_type_text ] template;
  desktop_entry = writeText "swayimg.desktop" entry_text;
in
adapter {
  port = ports.flavors.applications.images.viewer;
  name = "swayimg";
  receivers = [ preferences ];
  settings = structure "swayimg" {
    package = field type.derivation { default = packages.swayimg; };
  };
  implementation =
    {
      settings,
      node,
      entries,
      ...
    }:
    {
      interface.default = node.default_viewer == entries.adapter;
      interface.application = {
        command = "swayimg";
        desktop_entry = "swayimg.desktop";
        inherit media_types;
      };
      contributions = [
        (contribution preferences {
          programs = [ settings.package ];
          files = [
            {
              path = ".config/swayimg/init.lua";
              source = "${./foreign_code/init.lua}";
            }
            {
              path = ".local/share/applications/swayimg.desktop";
              source = "${desktop_entry}";
            }
          ];
        })
      ];
    };
}
