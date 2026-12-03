let
  inherit (builtins) readFile replaceStrings;
  preference_template = readFile ./foreign_code/preference.conf;
in
{
  cache =
    packages: font_packages:
    packages.callPackage ./cache { inherit font_packages; };
  preference =
    family: generic_family:
    replaceStrings [ "@generic_family@" "@family@" ] [ generic_family family ]
      preference_template;
}
