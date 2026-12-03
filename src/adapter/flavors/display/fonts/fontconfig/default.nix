{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    readFile
    replaceStrings
    ;
  inherit (packages)
    callPackage
    fontconfig
    linkFarm
    symlinkJoin
    writeText
    ;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    ;
  inherit (cymenixos.linux.font_configuration) preference;
  inherit (cymenixos.linux.paths) font_cache;
  foreign_text = name: readFile (./foreign_code + "/${name}");
  replacement_rule =
    default_family: family:
    replaceStrings [ "@family@" "@default_family@" ] [ family default_family ] (
      foreign_text "replacement.conf"
    );
in
adapter {
  port = ports.flavors.display.fonts;
  name = "fontconfig";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation =
    { node, ... }:
    let
      inherit (node) families replacement;
      replacement_rules = map (replacement_rule replacement.family) replacement.families;
      preferences = concatStringsSep "" [
        (preference families.sans_serif "sans-serif")
        (preference families.serif "serif")
        (preference families.monospace "monospace")
        (preference families.emoji "emoji")
      ];
      default_file = writeText "52-default-fonts.conf" (
        replaceStrings [ "@preferences@" ] [ preferences ] (
          foreign_text "52-default-fonts.conf"
        )
      );
      local_file = writeText "local.conf" (
        replaceStrings [ "@replacements@" ] [ (concatStringsSep "" replacement_rules) ]
          (foreign_text "local.conf")
      );
      default_files = linkFarm "fontconfig-default-files" [
        {
          name = "52-default-fonts.conf";
          path = default_file;
        }
      ];
      package_files = "${fontconfig.out}/etc/fonts/conf.d";
      configuration_files = symlinkJoin {
        name = "fontconfig-conf.d";
        paths = [
          package_files
          default_files
        ];
        postBuild = ''
          for link in "$out"/*; do
            if [ ! -e "$link" ]; then
              ln --symbolic --force "${package_files}/$(basename "$link")" "$link"
            fi
          done
        '';
      };
      configuration_directory = linkFarm "fontconfig-configuration" [
        {
          name = "fonts.conf";
          path = entry_point;
        }
        {
          name = "local.conf";
          path = local_file;
        }
        {
          name = "conf.d";
          path = configuration_files;
        }
      ];
      entry_point = writeText "fonts.conf" (
        replaceStrings [ "@cache@" ] [ font_cache ] (foreign_text "fonts.conf")
      );
      x11_font_directory = callPackage ./x11_font_directory {
        font_packages = node.packages;
      };
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = node.packages ++ [
            fontconfig
            x11_font_directory
          ];
          configuration_files = [
            {
              path = "/etc/fonts";
              source = "${configuration_directory}";
            }
          ];
        })
      ];
    };
}
