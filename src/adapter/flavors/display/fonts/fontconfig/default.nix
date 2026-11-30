{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages)
    callPackage
    fontconfig
    linkFarm
    nerd-fonts
    symlinkJoin
    writeText
    ;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  header = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
  '';
  preference = generic_family: family: ''
    <alias binding="same">
      <family>${generic_family}</family>
      <prefer><family>${family}</family></prefer>
    </alias>
  '';
  assignment = ''<edit name="family" mode="assign" binding="same">'';
  replacement_match = default_family: family: ''
    <match target="pattern">
      <test name="family"><string>${family}</string></test>
      ${assignment}<string>${default_family}</string></edit>
    </match>
  '';
  entry_point = writeText "fonts.conf" ''
    ${header}
    <fontconfig>
      <dir>/usr/share/fonts</dir>
      <cachedir>/var/cache/fontconfig</cachedir>
      <include ignore_missing="yes">conf.d</include>
    </fontconfig>
  '';
in
adapter {
  port = ports.flavors.display.fonts;
  name = "fontconfig";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "fontconfig" {
    packages = field (type.list type.derivation) {
      default = [
        nerd-fonts.iosevka
        nerd-fonts.victor-mono
        nerd-fonts.lilex
      ];
    };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (node) families replacement;
      replacement_rule = replacement_match replacement.family;
      replacement_rules = map replacement_rule replacement.families;
      default_file = writeText "52-default-fonts.conf" ''
        ${header}
        <fontconfig>
        ${preference "sans-serif" families.sans_serif}
        ${preference "serif" families.serif}
        ${preference "monospace" families.monospace}
        ${preference "emoji" families.emoji}
        </fontconfig>
      '';
      local_file = writeText "local.conf" ''
        ${header}
        <fontconfig>
        ${concatStringsSep "\n" replacement_rules}
        </fontconfig>
      '';
      default_files = linkFarm "fontconfig-default-files" [
        {
          name = "52-default-fonts.conf";
          path = default_file;
        }
      ];
      configuration_files = symlinkJoin {
        name = "fontconfig-conf.d";
        paths = [
          "${fontconfig.out}/etc/fonts/conf.d"
          default_files
        ];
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
      x11_font_directory = callPackage ./x11_font_directory {
        font_packages = settings.packages;
      };
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = settings.packages ++ [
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
