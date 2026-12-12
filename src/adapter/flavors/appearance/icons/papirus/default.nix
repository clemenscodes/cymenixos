{ cymenixos, ... }:
let
  inherit (builtins) elem;
  inherit (cymenixos)
    adapter
    concern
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
  option_field =
    values: field (type.option (type.enumeration values)) { default = null; };
  folders = structure "papirus folders" {
    flavor = option_field folder_flavors;
    accent = option_field folder_accents;
  };
  default_folders = {
    flavor = "macchiato";
    accent = "blue";
  };
  mode_names = {
    dark_mode = "Papirus-Dark";
    light_mode = "Papirus-Light";
  };
  stated_value = value: fallback: if value == null then fallback else value;
in
adapter {
  port = ports.flavors.appearance.icons;
  name = "papirus";
  receivers = [ preferences ];
  settings = structure "papirus" {
    package = field type.derivation { default = catppuccin-papirus-folders; };
    name = option_field theme_names;
    folders = field folders { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      theme_concern = concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      theme_presence = theme != null;
      inherit (theme) identity;
      catppuccin_presence =
        theme_presence
        && identity.family == "catppuccin"
        && elem identity.variant folder_flavors
        && elem identity.accent folder_accents;
      theme_folders =
        if catppuccin_presence then
          {
            flavor = identity.variant;
            inherit (identity) accent;
          }
        else
          default_folders;
      theme_name =
        if theme_presence then mode_names.${theme.mode} else mode_names.dark_mode;
      name = stated_value settings.name theme_name;
      flavor = stated_value settings.folders.flavor theme_folders.flavor;
      accent = stated_value settings.folders.accent theme_folders.accent;
      icon_package = settings.package.override { inherit flavor accent; };
      theme_directory = "${icon_package}/share/icons/${name}";
      theme_link = directory: {
        path = "${directory}/${name}";
        target = theme_directory;
      };
    in
    {
      inherit (theme_concern) errors;
      interface = {
        inherit name;
        package = icon_package;
      };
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
