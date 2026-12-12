{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    filter
    head
    length
    match
    ;
  inherit (cymenixos)
    filling
    ;
  fonts = cymenixos.tree.nodes."flavors/display/fonts";
  dependencies.fonts = {
    text = { };
    monospace = { };
    symbols = { };
    serif = { };
  };
  font_package = name: {
    type = "derivation";
    inherit name;
    outPath = "/${name}";
  };
  stated_dependencies.fonts = {
    text.alice = {
      family = "Iosevka Nerd Font";
      size = 12;
      package = font_package "iosevka";
    };
    monospace.alice = {
      family = "Iosevka Nerd Font Mono";
      size = 12;
      package = font_package "iosevka";
    };
    symbols.alice = {
      family = "Noto Color Emoji";
      size = 12;
      package = font_package "noto";
    };
    serif = { };
  };
  serif_dependencies.fonts = stated_dependencies.fonts // {
    serif.alice = {
      family = "DejaVu Serif";
      size = 12;
      package = font_package "dejavu";
    };
  };
  bound_outcome =
    stated_dependencies: value:
    rendering_fontconfig.implementation {
      node = filling {
        type = fonts.port.settings;
        inherit value;
      };
      dependencies = stated_dependencies;
    };
  bound_hierarchy =
    stated_dependencies: value:
    (head (bound_outcome stated_dependencies value).contributions).value;
  bound_text =
    stated_dependencies: value:
    (head (bound_hierarchy stated_dependencies value).configuration_files).source;
  family_presence =
    text: family: generic_family:
    let
      generic_pattern = "<family>${generic_family}</family>";
      family_pattern = "<prefer><family>${family}</family>";
      preference_pattern = ".*${generic_pattern}\n  ${family_pattern}.*";
    in
    match preference_pattern text != null;
  stated_text = bound_text stated_dependencies { };
  fontconfig_name = cymenixos.packages.fontconfig.name;
  bound_families = text: {
    sans_serif = family_presence text "Iosevka Nerd Font" "sans-serif";
    serif = family_presence text "Iosevka Nerd Font" "serif";
    monospace = family_presence text "Iosevka Nerd Font Mono" "monospace";
    emoji = family_presence text "Noto Color Emoji" "emoji";
  };
  every_family = {
    sans_serif = true;
    serif = true;
    monospace = true;
    emoji = true;
  };
  inherit (fonts.adapters) fontconfig;
  node = filling {
    type = fonts.port.settings;
    value = {
      packages = [ cymenixos.packages.nerd-fonts.iosevka ];
      families = {
        monospace = "Iosevka";
        sans_serif = "Iosevka";
        serif = "Iosevka";
      };
      replacement = {
        family = "Iosevka";
        families = [ "Arial" ];
      };
    };
  };
  outcome = fontconfig.implementation { inherit node dependencies; };
  contribution_receivers = map (
    contribution: contribution.receiver.key
  ) outcome.contributions;
  hierarchy = (head outcome.contributions).value;
  package_name = package: package.name;
  configuration_file = head hierarchy.configuration_files;
  program_names = map package_name hierarchy.programs;
  matching_names = pattern: filter (name: match pattern name != null);
  source_pattern = "/nix/store/[a-z0-9]+-fontconfig-configuration";
  file_text = _: text: text;
  link_line = entry: "${entry.name} -> ${entry.path}";
  link_listing = _: entries: concatStringsSep "\n" (map link_line entries);
  text_packages = cymenixos.packages // {
    writeText = file_text;
    linkFarm = link_listing;
  };
  text_cymenixos = cymenixos // {
    packages = text_packages;
  };
  text_fontconfig = import ../. { cymenixos = text_cymenixos; };
  text_outcome = text_fontconfig.implementation { inherit node dependencies; };
  text_hierarchy = (head text_outcome.contributions).value;
  text_file = head text_hierarchy.configuration_files;
  entry_pattern = "fonts[.]conf -> (.*)\nlocal[.]conf -> .*";
  entry_text = head (match entry_pattern text_file.source);
  pattern_presence = pattern: match ".*${pattern}.*" entry_text != null;
  rendering_node = filling {
    type = fonts.port.settings;
    value.rendering = {
      hinting = "full_hinting";
      antialiasing = "presence";
      subpixel = {
        order = "rgb_order";
        filter = "light_filter";
      };
      bitmaps = "outline_fonts";
    };
  };
  join_text =
    arguments: concatStringsSep "\n" (arguments.paths ++ [ arguments.postBuild ]);
  rendering_packages = text_packages // {
    symlinkJoin = join_text;
  };
  rendering_fontconfig = import ../. {
    cymenixos = text_cymenixos // {
      packages = rendering_packages;
    };
  };
  rendering_text =
    stated_node:
    let
      rendering_outcome = rendering_fontconfig.implementation {
        node = stated_node;
        inherit dependencies;
      };
      rendering_hierarchy = (head rendering_outcome.contributions).value;
    in
    (head rendering_hierarchy.configuration_files).source;
  rule_presence =
    stated_node: rule:
    match ".*/share/fontconfig/conf[.]avail/${rule}.*" (rendering_text stated_node)
    != null;
  removal_presence =
    stated_node: match ".*rm --force.*" (rendering_text stated_node) != null;
  stated_rules = [
    "10-hinting-full[.]conf"
    "10-yes-antialias[.]conf"
    "10-sub-pixel-rgb[.]conf"
    "11-lcdfilter-light[.]conf"
    "70-no-bitmaps-and-emoji[.]conf"
  ];
  open_node = filling {
    type = fonts.port.settings;
    value = { };
  };
  default_text = rendering_text open_node;
  open_preferences = match ".*<prefer>.*" default_text != null;
in
[
  {
    name = "fonts.conf reads /usr/share/fonts with the cache the hierarchy built";
    outcome = {
      hierarchy = pattern_presence "<dir>/usr/share/fonts</dir>";
      cache = pattern_presence "<cachedir>/usr/lib/fontconfig/cache</cachedir>";
    };
    expectation = {
      hierarchy = true;
      cache = true;
    };
  }
  {
    name = "fonts.conf names no directory of the store";
    outcome = pattern_presence "<dir>/nix/store/[^<]*</dir>";
    expectation = false;
  }
  {
    name = "fontconfig fills the hierarchy of the base and nothing else";
    outcome = contribution_receivers;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "fontconfig installs the fonts of the port, the library and the X11 fonts";
    outcome = [
      (length (matching_names "fontconfig-.*" program_names))
      (length (matching_names "X11-fonts" program_names))
      (length program_names)
    ];
    expectation = [
      1
      1
      3
    ];
  }
  {
    name = "fontconfig links its configuration directory into /etc/fonts";
    outcome = {
      inherit (configuration_file) path;
      source = match source_pattern configuration_file.source != null;
    };
    expectation = {
      path = "/etc/fonts";
      source = true;
    };
  }
  {
    name = "the packages of the fonts are no setting of fontconfig";
    outcome = fontconfig.settings.fields;
    expectation = { };
  }
  {
    name = "fontconfig keeps the rendering rules of fontconfig by default";
    outcome = removal_presence open_node;
    expectation = false;
  }
  {
    name = "fontconfig prefers no family where the port names none";
    outcome = open_preferences;
    expectation = false;
  }
  {
    name = "the stated hinting, antialiasing, subpixels and bitmaps replace their rules";
    outcome = map (rule_presence rendering_node) stated_rules;
    expectation = [
      true
      true
      true
      true
      true
    ];
  }
  {
    name = "a stated rule removes the rule of fontconfig it replaces";
    outcome = removal_presence rendering_node;
    expectation = true;
  }
  {
    name = "the fonts of the appearance of the flavor reach the preferred families";
    outcome = bound_families stated_text;
    expectation = every_family;
  }
  {
    name = "a stated family of the port wins over the font of the appearance";
    outcome = family_presence (bound_text stated_dependencies {
      families.monospace = "Lilex";
    }) "Lilex" "monospace";
    expectation = true;
  }
  {
    name = "an exception of the appearance overrides the family of a font";
    outcome = family_presence (bound_text stated_dependencies {
      appearance.fonts.symbols.family = "Twemoji";
    }) "Twemoji" "emoji";
    expectation = true;
  }
  {
    name = "the serif font of the appearance is the family for serif";
    outcome = family_presence (bound_text serif_dependencies
      { }
    ) "DejaVu Serif" "serif";
    expectation = true;
  }
  {
    name = "the serif font of the appearance joins the packages";
    outcome = map package_name (bound_hierarchy serif_dependencies { }).programs;
    expectation = [
      "iosevka"
      "noto"
      "dejavu"
      fontconfig_name
      "X11-fonts"
    ];
  }
  {
    name = "an exception that declines the serif font gives serif the font of text";
    outcome = family_presence (bound_text serif_dependencies {
      appearance.fonts.serif.presence = "absence";
    }) "Iosevka Nerd Font" "serif";
    expectation = true;
  }
  {
    name = "an exception that declines the fonts keeps the families of fontconfig";
    outcome =
      match ".*<prefer>.*" (
        bound_text stated_dependencies {
          appearance.fonts = {
            text.presence = "absence";
            monospace.presence = "absence";
            symbols.presence = "absence";
            serif.presence = "absence";
          };
        }
      ) != null;
    expectation = false;
  }
  {
    name = "the packages of the bound fonts join the packages of the port once";
    outcome =
      map package_name
        (bound_hierarchy stated_dependencies {
          packages = [
            (font_package "iosevka")
            (font_package "lilex")
          ];
        }).programs;
    expectation = [
      "iosevka"
      "lilex"
      "noto"
      fontconfig_name
      "X11-fonts"
    ];
  }
  {
    name = "a replacement without a family replaces with the font of text";
    outcome =
      match ".*<string>Iosevka Nerd Font</string>.*" (
        bound_text stated_dependencies {
          replacement.families = [ "Ubuntu" ];
        }
      ) != null;
    expectation = true;
  }
  {
    name = "a replacement without a family and without a font of text is an error";
    outcome =
      map (font_error: font_error.path)
        (bound_outcome dependencies {
          replacement.families = [ "Ubuntu" ];
        }).errors;
    expectation = [
      [
        "replacement"
        "family"
      ]
    ];
  }
  {
    name = "without the fonts of the appearance the families stay those of fontconfig";
    outcome = match ".*<prefer>.*" (bound_text dependencies { }) != null;
    expectation = false;
  }
]
