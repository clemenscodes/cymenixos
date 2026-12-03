{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    ports
    structure
    type
    ;
  inherit (cymenixos.packages) catppuccin-papirus-folders hicolor-icon-theme;
  inherit (structure) field;
  inherit (cymenixos.ports) preferences;
  icon_directories = [
    ".icons"
    ".local/share/icons"
  ];
  theme_names = [
    "Papirus"
    "Papirus-Dark"
    "Papirus-Light"
  ];
  folder_flavors = [
    "latte"
    "frappe"
    "macchiato"
    "mocha"
  ];
  folder_accents = [
    "rosewater"
    "flamingo"
    "pink"
    "mauve"
    "red"
    "maroon"
    "peach"
    "yellow"
    "green"
    "teal"
    "sky"
    "sapphire"
    "blue"
    "lavender"
  ];
  folders = structure "papirus folders" {
    flavor = field (type.enumeration folder_flavors) { default = "macchiato"; };
    accent = field (type.enumeration folder_accents) { default = "blue"; };
  };
in
adapter {
  port = ports.flavors.appearance.icons;
  name = "papirus";
  receivers = [ preferences ];
  settings = structure "papirus" {
    package = field type.derivation { default = catppuccin-papirus-folders; };
    name = field (type.enumeration theme_names) { default = "Papirus-Dark"; };
    folders = field folders { default = { }; };
  };
  implementation =
    { settings, ... }:
    let
      inherit (settings) name;
      icon_package = settings.package.override {
        inherit (settings.folders) flavor accent;
      };
      theme_directory = "${icon_package}/share/icons/${name}";
      theme_link = directory: {
        path = "${directory}/${name}";
        target = theme_directory;
      };
    in
    {
      interface = { inherit name; };
      contributions = [
        (contribution preferences {
          programs = [
            icon_package
            hicolor-icon-theme
          ];
          links = map theme_link icon_directories;
        })
      ];
    };
}
