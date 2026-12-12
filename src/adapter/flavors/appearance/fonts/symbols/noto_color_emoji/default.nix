{ cymenixos, ... }:
let
  inherit (cymenixos) appearance packages ports;
in
appearance.font_adapter {
  port = ports.flavors.appearance.fonts.symbols;
  name = "noto_color_emoji";
  family = "Noto Color Emoji";
  package = packages.noto-fonts-color-emoji;
  file = "share/fonts/noto/NotoColorEmoji.ttf";
  features = {
    ligatures = "absence";
    icons = "absence";
  };
}
