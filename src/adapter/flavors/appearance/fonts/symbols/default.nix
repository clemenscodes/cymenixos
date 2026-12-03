{ cymenixos, ... }:
let
  inherit (cymenixos) authority cost port;
  inherit (cymenixos.appearance) structures;
in
port {
  adapter_cost = cost.activation;
  markers = [ authority.account_marker ];
  settings = structures.font_settings;
  interface = structures.font;
}
