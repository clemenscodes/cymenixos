{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    ;
  inherit (cymenixos.authority) account_marker;
in
port {
  adapters = cardinality.multiple "user";
  adapter_cost = cost.activation;
  markers = [ account_marker ];
  admission = {
    port = ports.system.users;
    setting = "accounts";
  };
  binding = {
    port = ports.flavors;
    marker = account_marker;
  };
}
