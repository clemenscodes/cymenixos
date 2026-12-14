{ cymenixos, ... }:
let
  inherit (builtins)
    attrValues
    filter
    readFile
    replaceStrings
    ;
  inherit (cymenixos)
    adapter
    ports
    ;
  inherit (cymenixos.packages) fontconfig lib writeText;
  inherit (lib)
    concatMapStrings
    concatStrings
    mapAttrsToList
    optional
    optionalString
    unique
    ;
  generic_families = fonts: {
    text = [ "sans-serif" ] ++ optional (fonts.serif == null) "serif";
    serif = [ "serif" ];
    monospace = [ "monospace" ];
    symbols = [ "emoji" ];
  };
  foreign_text = name: readFile (./foreign_code + "/${name}");
  inherit (cymenixos.tree.families."flavors/display/fonts/fontconfig_family")
    cache
    preference
    ;
  font_directory =
    package:
    replaceStrings [ "@package@" ] [ "${package}" ] (foreign_text "directory.conf");
  font_presence = font: font != null;
  use_preferences =
    fonts: use_name: font:
    let
      family_preference = preference font.family;
      families = (generic_families fonts).${use_name};
    in
    optionalString (font_presence font) (
      concatMapStrings family_preference families
    );
  font_package = font: font.package;
  configuration_path = ".config/fontconfig/conf.d/50-appearance.conf";
in
adapter {
  port = ports.flavors.appearance.fonts;
  name = "fontconfig";
  kernel_interfaces = [ "linux" ];
  realizations = [ "home" ];
  implementation =
    { dependencies, ... }:
    let
      inherit (dependencies) fonts;
      stated_fonts = filter font_presence (attrValues fonts);
      font_packages = unique (map font_package stated_fonts);
      directories = concatMapStrings font_directory font_packages;
      font_cache = cache font_packages;
      cache_line = "<cachedir>${font_cache}</cachedir>";
      use_texts = mapAttrsToList (use_preferences fonts) fonts;
      preference_text = concatStrings use_texts;
      configuration = writeText "50-appearance.conf" (
        replaceStrings
          [ "@directories@" "@cache@" "@preferences@" ]
          [
            directories
            cache_line
            preference_text
          ]
          (foreign_text "50-appearance.conf")
      );
    in
    {
      interface.realization.home = [
        {
          programs = [ fontconfig ];
          files = [
            {
              path = configuration_path;
              source = "${configuration}";
            }
          ];
        }
      ];
    };
}
