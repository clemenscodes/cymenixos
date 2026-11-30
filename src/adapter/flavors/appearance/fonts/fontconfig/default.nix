{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    attrValues
    filter
    readFile
    replaceStrings
    ;
  inherit (packages) fontconfig lib writeText;
  inherit (lib)
    concatMapStrings
    concatStrings
    mapAttrsToList
    optionalString
    unique
    ;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  inherit (ports) preferences;
  generic_families = {
    text = [
      "sans-serif"
      "serif"
    ];
    monospace = [ "monospace" ];
    symbols = [ "emoji" ];
  };
  foreign_text = name: readFile (./foreign_code + "/${name}");
  preference =
    family: generic_family:
    replaceStrings [ "@generic_family@" "@family@" ] [ generic_family family ] (
      foreign_text "preference.conf"
    );
  font_directory =
    package:
    replaceStrings [ "@package@" ] [ "${package}" ] (foreign_text "directory.conf");
  font_presence = font: font != null;
  use_preferences =
    use_name: font:
    let
      family_preference = preference font.family;
      families = generic_families.${use_name};
    in
    optionalString (font_presence font) (
      concatMapStrings family_preference families
    );
  font_package = font: font.package;
  configuration_path = ".config/fontconfig/conf.d/50-appearance.conf";
  cache_program = "${fontconfig.bin}/bin/fc-cache";
  cache_arguments = [ "--force" ];
  cache_step =
    process.program_step "font_cache" cache_program cache_arguments
      [ ];
in
adapter {
  port = ports.flavors.appearance.fonts;
  name = "fontconfig";
  receivers = [ preferences ];
  implementation =
    { dependencies, ... }:
    let
      stated_fonts = filter font_presence (attrValues dependencies);
      font_packages = unique (map font_package stated_fonts);
      directories = concatMapStrings font_directory font_packages;
      use_texts = mapAttrsToList use_preferences dependencies;
      preference_text = concatStrings use_texts;
      configuration = writeText "50-appearance.conf" (
        replaceStrings
          [ "@directories@" "@preferences@" ]
          [
            directories
            preference_text
          ]
          (foreign_text "50-appearance.conf")
      );
    in
    {
      contributions = [
        (contribution preferences {
          programs = [ fontconfig ];
          activation.steps = [ cache_step ];
          files = [
            {
              path = configuration_path;
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}
