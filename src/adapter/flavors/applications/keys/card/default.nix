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
  inherit (cymenixos.linux.structures.applications) sockets forwardings;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.hardware_tokens = type.map (
    type.adapter ports.flavors.security.tokens.hardware_token
  );
  settings = structure "card" {
    token = field type.text { default = "pkcs11:"; };
    forwardings = field forwardings { default = { }; };
  };
  interface = structure "card interface" {
    sockets = field sockets { };
  };
}
