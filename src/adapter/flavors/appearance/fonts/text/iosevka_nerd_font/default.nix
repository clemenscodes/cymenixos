{ cymenixos, ... }:
let
  inherit (cymenixos) appearance packages ports;
in
appearance.font_adapter {
  port = ports.flavors.appearance.fonts.text;
  name = "iosevka_nerd_font";
  family = "Iosevka Nerd Font";
  package = packages.nerd-fonts.iosevka;
  file = "share/fonts/truetype/NerdFonts/Iosevka/IosevkaNerdFont-Regular.ttf";
  features = {
    ligatures = "presence";
    icons = "presence";
  };
}
