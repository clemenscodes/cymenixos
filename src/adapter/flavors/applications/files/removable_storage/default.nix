{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    type
    ;
  inherit (ports.flavors.hardware.peripherals) removable_storage;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.removable_storage = type.adapter removable_storage;
}
