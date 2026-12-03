{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    port
    ports
    presence
    type
    ;
in
port {
  adapter_cost = cost.reboot;
  presence = presence.option;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    login = type.option (type.adapter ports.flavors.session.login);
  };
}
