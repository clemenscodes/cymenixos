{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.appearance) mode structures;
  identity = structure "theme identity" {
    family = field type.text { };
    variant = field type.text { };
    accent = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.account_marker ];
  settings = structure "theme" {
    shape = field structures.shape { default = { }; };
  };
  interface = structure "theme interface" {
    name = field type.text { };
    identity = field identity { };
    mode = field mode { };
    palette = field structures.palette { };
    shape = field structures.shape { };
  };
}
