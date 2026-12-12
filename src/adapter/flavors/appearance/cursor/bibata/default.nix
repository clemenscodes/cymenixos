{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    ports
    structure
    type
    ;
  inherit (cymenixos.packages) bibata-cursors writeText;
  inherit (structure) field;
  inherit (cymenixos.ports) preferences;
  icon_directories = [
    ".icons"
    ".local/share/icons"
  ];
in
adapter {
  port = ports.flavors.appearance.cursor;
  name = "bibata";
  receivers = [ preferences ];
  settings = structure "bibata" {
    package = field type.derivation { default = bibata-cursors; };
    name = field type.text { default = "Bibata-Modern-Classic"; };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (node) size;
      inherit (settings) name package;
      index_theme = writeText "index.theme" ''
        [Icon Theme]
        Name=Default
        Comment=Default Cursor Theme
        Inherits=${name}
      '';
      theme_directory = "${package}/share/icons/${name}";
      index_file = directory: {
        path = "${directory}/default/index.theme";
        source = "${index_theme}";
      };
      theme_link = directory: {
        path = "${directory}/${name}";
        target = theme_directory;
      };
      variables = [
        {
          name = "XCURSOR_THEME";
          value = name;
        }
        {
          name = "XCURSOR_SIZE";
          value = toString size;
        }
      ];
    in
    {
      interface = { inherit name size package; };
      contributions = [
        (contribution preferences {
          programs = [ package ];
          files = map index_file icon_directories;
          links = map theme_link icon_directories;
          session = { inherit variables; };
        })
      ];
    };
}
