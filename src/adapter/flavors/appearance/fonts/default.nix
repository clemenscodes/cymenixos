{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cost
    port
    type
    ;
  inherit (cymenixos.ports.flavors.appearance) fonts;
in
port {
  adapter_cost = cost.activation;
  markers = [ authority.account_marker ];
  dependencies = {
    fonts = {
      text = type.option (type.adapter fonts.text);
      monospace = type.option (type.adapter fonts.monospace);
      symbols = type.option (type.adapter fonts.symbols);
    };
  };
}
