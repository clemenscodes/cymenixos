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
  inherit (structure) field;
  inherit (cymenixos.applications.structures) sockets forwardings;
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.hardware_tokens = type.map (
    type.adapter ports.flavors.security.tokens.hardware_token
  );
  settings = structure "card" {
    token = field (type.option type.text) { default = null; };
    forwardings = field forwardings { default = { }; };
  };
  interface = structure "card interface" {
    sockets = field sockets { };
  };
}
