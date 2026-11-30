{ core, platform }:
let
  inherit (platform.tree) nodes;
  inherit (builtins)
    elemAt
    length
    match
    readFile
    split
    ;
  inherit (core.module_system) type;
  fontconfig = nodes."flavors/appearance/fonts".adapters.fontconfig;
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
  step_summary = step: {
    inherit (step) name predecessors;
    arguments = map argument_text step.invocation.arguments;
  };
  argument_text = argument: argument.text;
  every_use = {
    text = font text_family iosevka;
    monospace = font monospace_family iosevka;
    symbols = font symbol_family emoji;
  };
  monospace_use = {
    text = null;
    monospace = font monospace_family iosevka;
    symbols = null;
  };
  configuration =
    dependencies:
    let
      file = elemAt (home dependencies).files 0;
    in
    readFile file.source;
  every_text = configuration every_use;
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
  fixture = import ../../../../tests/fixture { inherit core platform; };
  fonts_flavor.appearance.fonts = {
    adapter = "fontconfig";
    monospace.adapter = "iosevka_nerd_font";
  };
  symbol_fonts.appearance.fonts.symbols.adapter = "noto_color_emoji";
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
  emoji_preference =
    arguments:
    preference_presence (readFile (rules_source arguments)) "emoji" symbol_family;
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
    name = "fontconfig renews the cache of its user after the home is placed";
    outcome = map step_summary (home every_use).activation.steps;
    expectation = [
      {
        name = "font_cache";
        predecessors = [ ];
        arguments = [ "--force" ];
      }
    ];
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
      alice = emoji_preference { alice = symbol_fonts; };
      bob = emoji_preference {
        alice = symbol_fonts;
        user = "bob";
      };
    };
    expectation = {
      alice = true;
      bob = false;
    };
  }
]
