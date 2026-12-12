{ cymenixos, ... }:
let
  inherit (cymenixos) appearance packages ports;
in
appearance.font_adapter {
  port = ports.flavors.appearance.fonts.serif;
  name = "dejavu_serif";
  family = "DejaVu Serif";
  package = packages.dejavu_fonts;
  file = "share/fonts/truetype/DejaVuSerif.ttf";
  features = {
    ligatures = "absence";
    icons = "absence";
  };
}
