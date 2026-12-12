{ cymenixos, platform, ... }:
let
  inherit (cymenixos) type;
  inherit (builtins)
    elemAt
    length
    match
    split
    ;
  file_text = _: text: text;
  text_packages = cymenixos.packages // {
    writeText = file_text;
  };
  text_cymenixos = cymenixos // {
    packages = text_packages;
  };
  fontconfig = import ../. { cymenixos = text_cymenixos; };
  font_package = name: {
    type = "derivation";
    inherit name;
    outPath = "/fonts/${name}";
  };
  iosevka = font_package "iosevka";
  emoji = font_package "emoji";
  font = family: package: {
    inherit family package;
    size = 12;
  };
  text_family = "Iosevka Nerd Font";
  monospace_family = "Iosevka Nerd Font Mono";
  symbol_family = "Noto Color Emoji";
  contribution =
    dependencies:
    let
      outcome = fontconfig.implementation { inherit dependencies; };
    in
    elemAt outcome.contributions 0;
  home = dependencies: (contribution dependencies).value;
  every_contribution = contribution every_use;
  every_use.fonts = {
    text = font text_family iosevka;
    monospace = font monospace_family iosevka;
    symbols = font symbol_family emoji;
    serif = null;
  };
  serif_family = "DejaVu Serif";
  serif_use.fonts = every_use.fonts // {
    serif = font serif_family (font_package "dejavu");
  };
  serif_preference = preference_presence (configuration serif_use);
  monospace_use.fonts = {
    text = null;
    monospace = font monospace_family iosevka;
    symbols = null;
    serif = null;
  };
  configuration =
    dependencies:
    let
      file = elemAt (home dependencies).files 0;
    in
    file.source;
  every_text = configuration every_use;
  cache_pattern = ".*<cachedir>/nix/store/[a-z0-9]+-fontconfig-cache</cachedir>.*";
  monospace_text = configuration monospace_use;
  entry_path = entry: entry.path;
  inherit (fixture) program_name;
  preference_pattern =
    generic: family:
    let
      prefix = ".*<family>${generic}</family>[[:space:]]*";
    in
    "${prefix}<prefer><family>${family}</family>.*";
  preference_presence =
    text: generic: family:
    match (preference_pattern generic family) text != null;
  every_preference = preference_presence every_text;
  monospace_preference = preference_presence monospace_text;
  family_presence =
    text: generic: match ".*<family>${generic}</family>.*" text != null;
  directory_presence =
    package: match ".*<dir>${package}/share/fonts</dir>.*" every_text != null;
  directory_count = (length (split "<dir>" every_text) - 1) / 2;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  fonts_flavor.appearance.fonts = {
    adapter = "fontconfig";
    monospace.adapter = "iosevka_nerd_font";
  };
  symbol_font.symbols.adapter = "noto_color_emoji";
  symbol_fonts.appearance.fonts = symbol_font;
  symbol_flavor.appearance.fonts = fonts_flavor.appearance.fonts // symbol_font;
  fonts_instance =
    arguments:
    fixture.instance (
      {
        flavor = fonts_flavor;
        scope = "appearance";
        key = "fonts";
      }
      // arguments
    );
  rules_source =
    arguments:
    let
      stated_instance = fonts_instance arguments;
      inherit (stated_instance) records;
      stated_home = fixture.receiver_work "preferences.(user)" records;
    in
    (elemAt stated_home.files 0).source;
  symbol_rules = rules_source { flavor = symbol_flavor; };
  plain_rules = rules_source { user = "bob"; };
in
[
  {
    name = "fontconfig writes its rules among the rules of the user";
    outcome = map entry_path (home every_use).files;
    expectation = [ ".config/fontconfig/conf.d/50-appearance.conf" ];
  }
  {
    name = "fontconfig brings its tools to its user";
    outcome = map program_name (home every_use).programs;
    expectation = [ "fontconfig" ];
  }
  {
    name = "the font of text is preferred for sans serif and serif";
    outcome = {
      sans_serif = every_preference "sans-serif" text_family;
      serif = every_preference "serif" text_family;
    };
    expectation = {
      sans_serif = true;
      serif = true;
    };
  }
  {
    name = "a serif font takes serif from the font of text";
    outcome = {
      serif = serif_preference "serif" serif_family;
      text = serif_preference "serif" text_family;
      sans_serif = serif_preference "sans-serif" text_family;
    };
    expectation = {
      serif = true;
      text = false;
      sans_serif = true;
    };
  }
  {
    name = "the monospaced font is preferred for monospace";
    outcome = every_preference "monospace" monospace_family;
    expectation = true;
  }
  {
    name = "the font of symbols is preferred for emoji";
    outcome = every_preference "emoji" symbol_family;
    expectation = true;
  }
  {
    name = "a package two uses share is one directory of fonts";
    outcome = {
      iosevka = directory_presence iosevka;
      emoji = directory_presence emoji;
      count = directory_count;
    };
    expectation = {
      iosevka = true;
      emoji = true;
      count = 2;
    };
  }
  {
    name = "a use the flavor leaves out is preferred for no generic family";
    outcome = {
      monospace = monospace_preference "monospace" monospace_family;
      serif = family_presence monospace_text "serif";
      emoji = family_presence monospace_text "emoji";
    };
    expectation = {
      monospace = true;
      serif = false;
      emoji = false;
    };
  }
  {
    name = "fontconfig builds no cache while the home is placed";
    outcome = (home every_use).activation.steps or [ ];
    expectation = [ ];
  }
  {
    name = "the file of fontconfig names the cache built with the generation";
    outcome = match cache_pattern every_text != null;
    expectation = true;
  }
  {
    name = "the contribution of fontconfig conforms to the home of its user";
    outcome = type.errors {
      type = every_contribution.receiver.reception.structure;
      inherit (every_contribution) value;
    };
    expectation = [ ];
  }
  {
    name = "a machine with fontconfig for the fonts of alice and bob assembles";
    outcome = (fonts_instance { }).errors;
    expectation = [ ];
  }
  {
    name = "the font of symbols alice prefers reaches her rules alone";
    outcome = {
      alice = rules_source { alice = symbol_fonts; };
      bob = rules_source {
        alice = symbol_fonts;
        user = "bob";
      };
    };
    expectation = {
      alice = symbol_rules;
      bob = plain_rules;
    };
  }
]
