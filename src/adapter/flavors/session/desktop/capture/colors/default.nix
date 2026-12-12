{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field option_field;
  inherit (cymenixos.desktop.structures) chord;
  formats = type.enumeration [
    "hex"
    "rgb"
    "hsl"
    "hsv"
    "cmyk"
  ];
  copies = type.enumeration [
    "clipboard_absence"
    "clipboard_presence"
  ];
  chords = structure "colors chords" {
    picking = option_field chord;
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "colors" {
    chords = field chords { default = { }; };
    format = field formats { default = "hex"; };
    clipboard = field copies { default = "clipboard_absence"; };
  };
}
