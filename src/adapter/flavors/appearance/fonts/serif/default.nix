{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    ;
  inherit (cymenixos.appearance) structures;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.account_marker ];
  settings = structures.font_settings;
  interface = structures.font;
}
