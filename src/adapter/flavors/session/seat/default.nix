{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    type
    ;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.reboot;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    login = type.option (type.adapter ports.flavors.session.login);
  };
}
