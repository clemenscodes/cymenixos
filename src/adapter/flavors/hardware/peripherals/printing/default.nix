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
  sharing_scopes = type.enumeration [
    "machine"
    "network"
  ];
  address_field = field (type.option (type.list type.text)) { default = null; };
  addresses = structure "printing addresses" {
    server = address_field;
    clients = address_field;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.machine_marker ];
  settings = structure "printing" {
    addresses = field addresses { default = { }; };
    browsing = field (type.option type.boolean) { default = null; };
    default_sharing = field sharing_scopes { default = "machine"; };
  };
}
