{ cymenixos, ... }:
let
  inherit (cymenixos) appearance packages ports;
in
appearance.font_adapter {
  port = ports.flavors.appearance.fonts.monospace;
  name = "iosevka_nerd_font";
  family = "Iosevka Nerd Font Mono";
  package = packages.nerd-fonts.iosevka;
  file = "share/fonts/truetype/NerdFonts/Iosevka/IosevkaNerdFontMono-Regular.ttf";
  features = {
    ligatures = "presence";
    icons = "presence";
  };
}
