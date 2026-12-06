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
  browsing_states = type.enumeration [
    "activity"
    "inactivity"
  ];
  sharing_scopes = type.enumeration [
    "machine"
    "network"
  ];
  addresses = structure "printing addresses" {
    server = field (type.list type.text) { default = [ "127.0.0.1:631" ]; };
    clients = field (type.list type.text) { default = [ "127.0.0.1" ]; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "printing" {
    addresses = field addresses { default = { }; };
    browsing = field browsing_states { default = "activity"; };
    default_sharing = field sharing_scopes { default = "machine"; };
  };
}
