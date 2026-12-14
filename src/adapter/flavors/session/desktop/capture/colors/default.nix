{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field option_field;
  inherit (cymenixos.desktop.structures) chord key_binding;
  formats = type.enumeration [
    "hex"
    "rgb"
    "hsl"
    "hsv"
    "cmyk"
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
    clipboard = field type.boolean { default = false; };
  };
  interface = structure "colors interface" {
    key_bindings = list_field key_binding;
  };
}
