{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    packages
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (packages) nerd-fonts;
  families = structure "font families" {
    monospace = field type.text { };
    sans_serif = field type.text { };
    serif = field type.text { };
    emoji = field type.text { default = "Noto Color Emoji"; };
  };
  replacement = structure "font replacement" {
    family = field type.text { };
    families = list_field type.text;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "fonts" {
    packages = field (type.list type.derivation) {
      default = [
        nerd-fonts.iosevka
        nerd-fonts.victor-mono
        nerd-fonts.lilex
      ];
    };
    families = field families { };
    replacement = field replacement { };
  };
}
