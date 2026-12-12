{ cymenixos, platform, ... }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree) nodes;
  inherit (builtins) baseNameOf parseDrvName;
  font = nodes."flavors/appearance/fonts/symbols".adapters.noto_color_emoji;
  error_variant = stated_error: stated_error.variant;
  settings_errors =
    value:
    map error_variant (
      type.errors {
        type = font.settings;
        inherit value;
      }
    );
  settings = filling {
    type = font.settings;
    value = { };
  };
  inherit
    (font.implementation {
      node.size = 14;
      inherit settings;
    })
    interface
    ;
  package_name = (parseDrvName interface.package.name).name;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  font_flavor.appearance.fonts.symbols = {
    adapter = "noto_color_emoji";
    size = 11;
  };
  larger_font.appearance.fonts.symbols.size = 14;
  font_instance =
    arguments:
    fixture.instance (
      {
        flavor = font_flavor;
        scope = "appearance";
        key = "fonts.symbols";
      }
      // arguments
    );
  preferred_size =
    user:
    (font_instance {
      alice = larger_font;
      inherit user;
    }).interface.size;
in
[
  {
    name = "noto_color_emoji names the family Noto Color Emoji";
    outcome = interface.family;
    expectation = "Noto Color Emoji";
  }
  {
    name = "noto_color_emoji states the size of its port";
    outcome = interface.size;
    expectation = 14;
  }
  {
    name = "noto_color_emoji reads noto-fonts-color-emoji by default";
    outcome = package_name;
    expectation = "noto-fonts-color-emoji";
  }
  {
    name = "the interface of noto_color_emoji conforms to its port";
    outcome = type.errors {
      type = font.port.interface;
      value = interface;
    };
    expectation = [ ];
  }
  {
    name = "the package of noto_color_emoji is a derivation, never a text";
    outcome = settings_errors { package = "font"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a machine with noto_color_emoji for alice and bob assembles";
    outcome = (font_instance { }).errors;
    expectation = [ ];
  }
  {
    name = "the size alice prefers wins, and bob keeps that of the flavor";
    outcome = {
      alice = preferred_size "alice";
      bob = preferred_size "bob";
    };
    expectation = {
      alice = 14;
      bob = 11;
    };
  }
  {
    name = "noto_color_emoji names the file of its regular outline in its package";
    outcome = baseNameOf interface.file;
    expectation = "NotoColorEmoji.ttf";
  }
  {
    name = "noto_color_emoji states the ligatures of its font";
    outcome = interface.features.ligatures;
    expectation = "absence";
  }
]
