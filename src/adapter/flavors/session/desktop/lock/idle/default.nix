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
  inherit (ports.flavors) session;
  timeout = structure "idle timeout" {
    seconds = field type.integer { default = 3000; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    login = type.adapter session.login;
    screen = type.adapter session.desktop.lock.screen;
  };
  settings = structure "idle" {
    timeout = field timeout { default = { }; };
  };
}
