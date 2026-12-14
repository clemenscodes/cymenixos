{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (cymenixos) family packages;
  preference_template = readFile ./foreign_code/preference.conf;
in
family {
  cache_directory = "/usr/lib/fontconfig/cache";
  cache = font_packages: packages.callPackage ./cache { inherit font_packages; };
  preference =
    family_name: generic_family:
    replaceStrings [ "@generic_family@" "@family@" ] [ generic_family family_name ]
      preference_template;
}
