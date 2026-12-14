{ cymenixos, ... }:
let
  inherit (builtins)
    concatMap
    concatStringsSep
    filter
    readFile
    replaceStrings
    ;
  inherit (packages)
    callPackage
    findutils
    fontconfig
    lib
    linkFarm
    symlinkJoin
    writeShellApplication
    writeText
    ;
  inherit (lib)
    boolToString
    defaultTo
    getExe
    mapNullable
    optional
    optionalString
    unique
    ;
  inherit (cymenixos)
    adapter
    concern
    error
    packages
    ports
    ;
  fontconfig_family =
    cymenixos.tree.families."flavors/display/fonts/fontconfig_family";
  inherit (fontconfig_family) preference;
  font_cache = fontconfig_family.cache_directory;
  foreign_text = name: readFile (./foreign_code + "/${name}");
  replacement_rule =
    default_family: family:
    replaceStrings [ "@family@" "@default_family@" ] [ family default_family ] (
      foreign_text "replacement.conf"
    );
  family_preference =
    family: generic_family:
    optionalString (family != null) (preference family generic_family);
  rule_files = {
    hinting = {
      pattern = "10-hinting-*.conf";
      files = {
        no_hinting = "10-hinting-none.conf";
        slight_hinting = "10-hinting-slight.conf";
        medium_hinting = "10-hinting-medium.conf";
        full_hinting = "10-hinting-full.conf";
      };
    };
    antialiasing = {
      pattern = "10-*-antialias.conf";
      files = {
        "true" = "10-yes-antialias.conf";
        "false" = "10-no-antialias.conf";
      };
    };
    order = {
      pattern = "10-sub-pixel-*.conf";
      files = {
        no_order = "10-sub-pixel-none.conf";
        rgb_order = "10-sub-pixel-rgb.conf";
        bgr_order = "10-sub-pixel-bgr.conf";
        vertical_rgb_order = "10-sub-pixel-vrgb.conf";
        vertical_bgr_order = "10-sub-pixel-vbgr.conf";
      };
    };
    filter = {
      pattern = "11-lcdfilter-*.conf";
      files = {
        no_filter = "11-lcdfilter-none.conf";
        default_filter = "11-lcdfilter-default.conf";
        light_filter = "11-lcdfilter-light.conf";
        legacy_filter = "11-lcdfilter-legacy.conf";
      };
    };
    bitmaps = {
      pattern = "70-*bitmaps*.conf";
      files = {
        every_bitmap = "70-yes-bitmaps.conf";
        emoji_bitmaps = "70-no-bitmaps-except-emoji.conf";
        outline_fonts = "70-no-bitmaps-and-emoji.conf";
      };
    };
  };
  rule_choice = rule_name: choice: {
    inherit (rule_files.${rule_name}) pattern;
    file = rule_files.${rule_name}.files.${choice};
    inherit choice;
  };
  choice_presence = rule: rule.choice != null;
  font_family = font: if font == null then null else font.family;
  font_packages = font: optional (font != null) font.package;
  replacement_error = error.mismatch.type {
    path = [
      "replacement"
      "family"
    ];
    expectation = "a family, or a node of flavors.(flavor).appearance.fonts.text";
    finding = "no family and no font of text";
  };
  cache_program = callPackage ./cache_program { inherit font_cache; };
  rule_lines =
    rule_directory: rule:
    concatStringsSep "\n" [
      "rm --force \"$out\"/${rule.pattern}"
      "ln --symbolic \"${rule_directory}/${rule.file}\" \"$out/${rule.file}\""
    ];
  cache_probe_program = writeShellApplication {
    name = "fontconfig-cache-probe";
    runtimeInputs = [ findutils ];
    text = ''
      if [ -d /var/cache/fontconfig ]; then
        scanned_cache=$(find /var/cache/fontconfig -name '*.cache-*' -print -quit)
        if [ -n "$scanned_cache" ]; then
          echo "probe: font cache $scanned_cache written at run time"
          exit 1
        fi
      fi
    '';
  };
  cache_probe = {
    name = "font_cache";
    invocation = cymenixos.process.invocation (getExe cache_probe_program) [ ];
    expectation = "fonts listed from the generation cache";
  };
in
adapter {
  port = ports.flavors.display.fonts;
  name = "fontconfig";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "root"
    "probes"
  ];
  required_realizations = [ "root" ];
  implementation =
    { node, dependencies, ... }:
    let
      inherit (node) replacement rendering;
      font_concern =
        use:
        concern {
          port = ports.flavors.appearance.fonts.${use};
          interface = cymenixos.appearance.shared_interface dependencies.fonts.${use};
          exception = node.appearance.fonts.${use};
          path = [
            "appearance"
            "fonts"
            use
          ];
        };
      text_concern = font_concern "text";
      monospace_concern = font_concern "monospace";
      symbols_concern = font_concern "symbols";
      serif_concern = font_concern "serif";
      concerns = [
        text_concern
        monospace_concern
        symbols_concern
        serif_concern
      ];
      concern_value = bound_concern: bound_concern.value;
      concern_errors = bound_concern: bound_concern.errors;
      bound_fonts = map concern_value concerns;
      text_family = font_family text_concern.value;
      serif_family = defaultTo text_family (font_family serif_concern.value);
      families = {
        sans_serif = defaultTo text_family node.families.sans_serif;
        serif = defaultTo serif_family node.families.serif;
        monospace = defaultTo (font_family monospace_concern.value) node.families.monospace;
        emoji = defaultTo (font_family symbols_concern.value) node.families.emoji;
      };
      replacement_family =
        if replacement == null then null else defaultTo text_family replacement.family;
      replacement_rules =
        if replacement_family == null then
          [ ]
        else
          map (replacement_rule replacement_family) replacement.families;
      replacement_errors = optional (
        replacement != null && replacement_family == null
      ) replacement_error;
      fonts = unique (node.packages ++ concatMap font_packages bound_fonts);
      preferences = concatStringsSep "" [
        (family_preference families.sans_serif "sans-serif")
        (family_preference families.serif "serif")
        (family_preference families.monospace "monospace")
        (family_preference families.emoji "emoji")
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
      rule_directory = "${fontconfig.out}/share/fontconfig/conf.avail";
      antialiasing_choice = mapNullable boolToString rendering.antialiasing;
      rendering_rules = filter choice_presence [
        (rule_choice "hinting" rendering.hinting)
        (rule_choice "antialiasing" antialiasing_choice)
        (rule_choice "order" rendering.subpixel.order)
        (rule_choice "filter" rendering.subpixel.filter)
        (rule_choice "bitmaps" rendering.bitmaps)
      ];
      rendering_lines = map (rule_lines rule_directory) rendering_rules;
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
          ${concatStringsSep "\n" rendering_lines}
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
        font_packages = fonts;
      };
    in
    {
      errors = concatMap concern_errors concerns ++ replacement_errors;
      interface.realization.probes = [ { probes = [ cache_probe ]; } ];
      interface.realization.root = [
        {
          programs = fonts ++ [
            fontconfig
            x11_font_directory
          ];
          program_caches = [ (getExe cache_program) ];
          configuration_files = [
            {
              path = "/etc/fonts";
              source = "${configuration_directory}";
            }
          ];
        }
      ];
    };
}
