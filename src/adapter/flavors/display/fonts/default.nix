{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (ports.flavors.appearance) fonts;
  inherit (structure) field list_field;
  option =
    values:
    field (type.option (type.enumeration values)) {
      default = null;
    };
  family = field (type.option type.text) { default = null; };
  families = structure "font families" {
    monospace = family;
    sans_serif = family;
    serif = family;
    emoji = family;
  };
  replacement = structure "font replacement" {
    inherit family;
    families = list_field type.text;
  };
  subpixel = structure "font subpixel rendering" {
    order = option [
      "no_order"
      "rgb_order"
      "bgr_order"
      "vertical_rgb_order"
      "vertical_bgr_order"
    ];
    filter = option [
      "no_filter"
      "default_filter"
      "light_filter"
      "legacy_filter"
    ];
  };
  rendering = structure "font rendering" {
    hinting = option [
      "no_hinting"
      "slight_hinting"
      "medium_hinting"
      "full_hinting"
    ];
    antialiasing = field (type.option type.boolean) { default = null; };
    subpixel = field subpixel { default = { }; };
    bitmaps = option [
      "every_bitmap"
      "emoji_bitmaps"
      "outline_fonts"
    ];
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies.fonts = {
    text = type.map (type.adapter fonts.text);
    monospace = type.map (type.adapter fonts.monospace);
    symbols = type.map (type.adapter fonts.symbols);
    serif = type.map (type.adapter fonts.serif);
  };
  settings = structure "fonts" {
    packages = list_field type.derivation;
    families = field families { default = { }; };
    replacement = field (type.option replacement) { default = null; };
    rendering = field rendering { default = { }; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
}
