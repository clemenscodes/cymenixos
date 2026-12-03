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
  inherit (builtins) readFile replaceStrings;
  inherit (packages) lib writeText;
  inherit (lib) optional;
  inherit (ports) preferences;
  template = readFile ./foreign_code/btop.conf;
  palette_template = readFile ./foreign_code/palette.theme;
  default_theme_name = "Default";
  palette_theme_name = "palette.theme";
  placeholders = [ "@color_theme@" ];
in
adapter {
  port = ports.flavors.applications.monitoring.resources;
  name = "btop";
  receivers = [ preferences ];
  settings = structure "btop" {
    package = structure.field type.derivation { default = packages.btop; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      theme_concern = cymenixos.concern {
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
      theme_name = if theme_presence then palette_theme_name else default_theme_name;
      configuration_text = replaceStrings placeholders [ theme_name ] template;
      configuration = writeText "btop.conf" configuration_text;
      configuration_entry = {
        path = ".config/btop/btop.conf";
        source = "${configuration}";
      };
      theme_file = writeText palette_theme_name (
        cymenixos.appearance.palette_text theme.palette palette_template
      );
      theme_entries = optional theme_presence {
        path = ".config/btop/themes/${palette_theme_name}";
        source = "${theme_file}";
      };
    in
    {
      inherit (theme_concern) errors;
      contributions = [
        (contribution preferences {
          programs = [ settings.package ];
          files = [ configuration_entry ] ++ theme_entries;
        })
      ];
    };
}
