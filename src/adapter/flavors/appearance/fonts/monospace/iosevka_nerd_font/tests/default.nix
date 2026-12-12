{ cymenixos, platform, ... }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree) nodes;
  inherit (builtins) baseNameOf parseDrvName;
  font = nodes."flavors/appearance/fonts/monospace".adapters.iosevka_nerd_font;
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
  font_flavor.appearance.fonts.monospace = {
    adapter = "iosevka_nerd_font";
    size = 11;
  };
  larger_font.appearance.fonts.monospace.size = 14;
  font_instance =
    arguments:
    fixture.instance (
      {
        flavor = font_flavor;
        scope = "appearance";
        key = "fonts.monospace";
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
    name = "iosevka_nerd_font names the family Iosevka Nerd Font Mono";
    outcome = interface.family;
    expectation = "Iosevka Nerd Font Mono";
  }
  {
    name = "iosevka_nerd_font states the size of its port";
    outcome = interface.size;
    expectation = 14;
  }
  {
    name = "iosevka_nerd_font reads nerd-fonts-iosevka by default";
    outcome = package_name;
    expectation = "nerd-fonts-iosevka";
  }
  {
    name = "the interface of iosevka_nerd_font conforms to its port";
    outcome = type.errors {
      type = font.port.interface;
      value = interface;
    };
    expectation = [ ];
  }
  {
    name = "the package of iosevka_nerd_font is a derivation, never a text";
    outcome = settings_errors { package = "font"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a machine with iosevka_nerd_font for alice and bob assembles";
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
    name = "iosevka_nerd_font names the file of its regular outline in its package";
    outcome = baseNameOf interface.file;
    expectation = "IosevkaNerdFontMono-Regular.ttf";
  }
  {
    name = "iosevka_nerd_font states the ligatures of its font";
    outcome = interface.features.ligatures;
    expectation = "presence";
  }
]
