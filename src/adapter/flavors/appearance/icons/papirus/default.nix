{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos)
    adapter
    concern
    ports
    structure
    type
    ;
  inherit (cymenixos.packages)
    callPackage
    hicolor-icon-theme
    lib
    papirus-icon-theme
    ;
  inherit (lib) getExe;
  inherit (cymenixos.appearance) nearest_color;
  inherit (structure) field;
  icon_directories = [
    ".icons"
    ".local/share/icons"
  ];
  theme_names = [
    "Papirus"
    "Papirus-Dark"
    "Papirus-Light"
  ];
  folder_colors = {
    adwaita = "#93c0ea";
    black = "#4f4f4f";
    blue = "#5294e2";
    bluegrey = "#607d8b";
    breeze = "#57b8ec";
    brown = "#ae8e6c";
    carmine = "#a30002";
    cyan = "#00bcd4";
    darkcyan = "#45abb7";
    deeporange = "#eb6637";
    green = "#87b158";
    grey = "#8e8e8e";
    indigo = "#5c6bc0";
    magenta = "#ca71df";
    nordic = "#81a1c1";
    orange = "#ee923a";
    palebrown = "#d1bfae";
    paleorange = "#eeca8f";
    pink = "#f06292";
    red = "#e25252";
    teal = "#16a085";
    violet = "#7e57c2";
    white = "#e4e4e4";
    yellow = "#f9bd30";
  };
  folder_color_names = attrNames folder_colors;
  option_field =
    values: field (type.option (type.enumeration values)) { default = null; };
  folders = structure "papirus folders" {
    color = option_field folder_color_names;
  };
  mode_names = {
    dark_mode = "Papirus-Dark";
    light_mode = "Papirus-Light";
  };
  stated_value = value: fallback: if value == null then fallback else value;
  cache_program = callPackage ./cache_program { };
in
adapter {
  port = ports.flavors.appearance.icons;
  name = "papirus";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "home"
    "root"
  ];
  required_realizations = [ "root" ];
  settings = structure "papirus" {
    package = field type.derivation { default = papirus-icon-theme; };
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
      theme_color =
        if theme_presence then
          nearest_color folder_colors theme.palette.accent
        else
          null;
      theme_name =
        if theme_presence then mode_names.${theme.mode} else mode_names.dark_mode;
      name = stated_value settings.name theme_name;
      color = stated_value settings.folders.color theme_color;
      icon_package = settings.package.override { inherit color; };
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
        realization = {
          home = [
            {
              programs = [
                icon_package
                hicolor-icon-theme
              ];
              links = map theme_link icon_directories;
            }
          ];
          root = [ { program_caches = [ (getExe cache_program) ]; } ];
        };
      };
    };
}
