{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  accelerations = type.enumeration [
    "adaptive_profile"
    "flat_profile"
  ];
  directions = type.enumeration [
    "natural_scrolling"
    "traditional_scrolling"
  ];
  acceleration = type.option accelerations;
  scrolling = type.option directions;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "pointer" {
    acceleration = field acceleration { default = null; };
    scrolling = field scrolling { default = null; };
  };
  interface = structure "pointer interface" {
    acceleration = field acceleration { };
    scrolling = field scrolling { };
  };
}
